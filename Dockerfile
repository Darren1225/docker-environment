# ===================================================
# Stage 1: Base Environment
# ===================================================
FROM ubuntu:26.04 AS base

ENV DEBIAN_FRONTEND=noninteractive
ENV TZ=Asia/Taipei

# Setup Timezone and remove default ubuntu user to free UID 1000
RUN apt-get update && apt-get install -y --no-install-recommends tzdata sudo && \
    ln -snf /usr/share/zoneinfo/$TZ /etc/localtime && \
    echo $TZ > /etc/timezone && \
    (userdel -r ubuntu || true)

# Create custom non-root user
ARG USERNAME=darren
ARG USER_UID=1000
ARG USER_GID=1000

RUN groupadd --gid ${USER_GID} ${USERNAME} && \
    useradd --uid ${USER_UID} --gid ${USER_GID} --create-home --shell /bin/bash ${USERNAME} && \
    echo "${USERNAME} ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/${USERNAME} && \
    chmod 0440 /etc/sudoers.d/${USERNAME} && \
    rm -rf /var/lib/apt/lists/*

# ===================================================
# Stage 2: Toolchain Provider
# ===================================================
FROM base AS toolchain
USER root

# Install required build tools (Using cmake for SystemC)
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential git curl wget ca-certificates \
    python3 python3-pip cmake autoconf flex bison \
    help2man perl libfl-dev zlib1g-dev && \
    ln -sf /usr/bin/python3 /usr/local/bin/python && \
    rm -rf /var/lib/apt/lists/*

# ===================================================
# Stage 3: Verilator Build
# ===================================================
FROM toolchain AS build_verilator
WORKDIR /build

ARG VERILATOR_TAG=v5.034
RUN git clone --depth 1 --branch ${VERILATOR_TAG} https://github.com/verilator/verilator.git && \
    cd verilator && \
    autoconf && \
    ./configure --prefix=/opt/verilator && \
    make -j$(nproc) && \
    make install

# ===================================================
# Stage 4: SystemC Build (Using CMake)
# ===================================================
FROM toolchain AS build_systemc
WORKDIR /build

ARG SYSTEMC_TAG=2.3.4
RUN git clone --depth 1 --branch ${SYSTEMC_TAG} https://github.com/accellera-official/systemc.git && \
    cmake -S systemc -B build_dir \
        -DCMAKE_CXX_STANDARD=17 \
        -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
        -DCMAKE_INSTALL_PREFIX=/opt/systemc && \
    cmake --build build_dir -j$(nproc) && \
    cmake --install build_dir   

# ===================================================
# Stage 5: Final Release
# ===================================================
FROM toolchain AS release
ARG USERNAME=darren

# Copy compiled binaries from builder stages
COPY --from=build_verilator /opt/verilator /opt/verilator
COPY --from=build_systemc /opt/systemc /opt/systemc

# Setup Environment Variables
# ENV VERILATOR_ROOT=/opt/verilator
ENV SYSTEMC_HOME=/opt/systemc
# ENV PATH="/opt/verilator/bin:${PATH}"

# Ensure correct lib path dynamically
RUN if [ -d /opt/systemc/lib-linux64 ]; then \
        echo "export LD_LIBRARY_PATH=/opt/systemc/lib-linux64:\$LD_LIBRARY_PATH" >> /home/${USERNAME}/.bashrc; \
    else \
        echo "export LD_LIBRARY_PATH=/opt/systemc/lib:\$LD_LIBRARY_PATH" >> /home/${USERNAME}/.bashrc; \
    fi && \
    echo "export PATH=/opt/verilator/bin:\$PATH" >> /home/${USERNAME}/.bashrc

# Inject the environment manager script
COPY eman.sh /usr/local/bin/eman
RUN chmod +x /usr/local/bin/eman && \
    chown -R ${USERNAME}:${USERNAME} /opt/verilator /opt/systemc

USER ${USERNAME}
WORKDIR /home/${USERNAME}/workspace

CMD ["/bin/bash"]