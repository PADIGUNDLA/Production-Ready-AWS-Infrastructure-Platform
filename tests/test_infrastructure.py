import ipaddress
import json
import re
import unittest
from pathlib import Path


ROOT = Path(__file__).resolve().parents[1]


def variable_default(tf_file, variable_name):
    source = tf_file.read_text(encoding="utf-8")
    match = re.search(
        rf'variable "{re.escape(variable_name)}"\s*\{{(?P<body>.*?)\n\}}',
        source,
        re.DOTALL,
    )
    if not match:
        raise AssertionError(f"Variable {variable_name!r} is missing from {tf_file}")

    default = re.search(r'default\s*=\s*(\[[^\]]*\]|"[^"]*")', match.group("body"))
    if not default:
        raise AssertionError(f"Default for {variable_name!r} is missing")
    return json.loads(default.group(1))


def resource_block(source, resource_type, resource_name):
    marker = f'resource "{resource_type}" "{resource_name}"'
    start = source.index(marker)
    opening = source.index("{", start)
    depth = 0
    for index in range(opening, len(source)):
        if source[index] == "{":
            depth += 1
        elif source[index] == "}":
            depth -= 1
            if depth == 0:
                return source[opening : index + 1]
    raise AssertionError(f"Unclosed resource block {marker!r}")


class InfrastructureInvariantTests(unittest.TestCase):
    def test_environment_subnets_are_inside_vpc_and_do_not_overlap(self):
        for environment in ("dev", "prod"):
            tf_file = ROOT / "environments" / environment / "variables.tf"
            vpc = ipaddress.ip_network(variable_default(tf_file, "vpc_cidr"))
            subnets = []
            for variable in (
                "public_subnet_cidrs",
                "app_subnet_cidrs",
                "database_subnet_cidrs",
            ):
                cidrs = variable_default(tf_file, variable)
                self.assertEqual(len(cidrs), 2, f"{environment}: {variable}")
                subnets.extend(ipaddress.ip_network(cidr) for cidr in cidrs)

            for subnet in subnets:
                self.assertTrue(subnet.subnet_of(vpc), f"{environment}: {subnet} is outside {vpc}")
            for index, subnet in enumerate(subnets):
                for other in subnets[index + 1 :]:
                    self.assertFalse(subnet.overlaps(other), f"{environment}: {subnet} overlaps {other}")

    def test_database_is_private_and_ingress_is_app_only(self):
        rds = (ROOT / "modules" / "rds" / "main.tf").read_text(encoding="utf-8")
        self.assertRegex(rds, r"publicly_accessible\s*=\s*false")

        security_groups = (ROOT / "modules" / "security-groups" / "main.tf").read_text(
            encoding="utf-8"
        )
        database_group = resource_block(
            security_groups, "aws_security_group", "database"
        )
        database_rule = resource_block(
            security_groups, "aws_vpc_security_group_ingress_rule", "database_from_app"
        )
        self.assertRegex(database_group, r"egress\s*=\s*\[\]")
        self.assertRegex(
            database_rule,
            r"referenced_security_group_id\s*=\s*aws_security_group\.app\.id",
        )
        self.assertNotIn("cidr_ipv4", database_rule)
        self.assertRegex(database_rule, r"from_port\s*=\s*var\.database_port")

        app_rule = resource_block(
            security_groups, "aws_vpc_security_group_ingress_rule", "app_from_alb"
        )
        self.assertRegex(
            app_rule,
            r"referenced_security_group_id\s*=\s*aws_security_group\.alb\.id",
        )
        app_group = resource_block(security_groups, "aws_security_group", "app")
        self.assertNotRegex(app_group, r'protocol\s*=\s*"-1"')
        self.assertIn('cidr_blocks = ["0.0.0.0/0"]', app_group)

    def test_only_application_routes_use_nat(self):
        network = (ROOT / "modules" / "vpc" / "main.tf").read_text(encoding="utf-8")
        app_route = resource_block(network, "aws_route", "app_nat")
        self.assertIn("nat_gateway_id", app_route)
        self.assertNotRegex(network, r'resource "aws_route" "database')

    def test_instance_role_is_limited_to_ssm_management_policy(self):
        iam = (ROOT / "modules" / "iam" / "main.tf").read_text(encoding="utf-8")
        self.assertIn(
            "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore",
            iam,
        )
        self.assertNotIn("aws_iam_role_policy\" \"ec2", iam)
        self.assertNotRegex(iam, r"aws_access_key|aws_secret_access_key")

    def test_remote_state_uses_native_s3_lockfile(self):
        for environment in ("dev", "prod"):
            backend = (ROOT / "environments" / environment / "backend.tf").read_text(
                encoding="utf-8"
            )
            self.assertRegex(backend, r'use_lockfile\s*=\s*true')


if __name__ == "__main__":
    unittest.main()
