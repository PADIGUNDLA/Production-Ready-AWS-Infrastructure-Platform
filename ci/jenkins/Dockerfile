FROM golang:1.27 AS go-toolchain

FROM jenkins/jenkins:lts-jdk21
USER root

RUN apt-get update \
    && apt-get install --no-install-recommends -y ca-certificates curl docker.io git tar \
    && rm -rf /var/lib/apt/lists/*

COPY --from=go-toolchain /usr/local/go /usr/local/go
ENV GOROOT=/usr/local/go
ENV PATH="/usr/local/go/bin:${PATH}"

COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

ARG HELM_VERSION=v4.3.1
ARG KUBECTL_VERSION=v1.37.0
RUN curl -fsSLo /tmp/helm.tar.gz "https://get.helm.sh/helm-${HELM_VERSION}-linux-amd64.tar.gz" \
    && tar -xzf /tmp/helm.tar.gz -C /tmp \
    && install /tmp/linux-amd64/helm /usr/local/bin/helm \
    && curl -fsSLo /usr/local/bin/kubectl "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl" \
    && chmod 0755 /usr/local/bin/kubectl \
    && rm -rf /tmp/helm.tar.gz /tmp/linux-amd64

USER jenkins
