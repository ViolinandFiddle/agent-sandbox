# ==============================================================================
# AGENT SANDBOX - Dockerfile
# ==============================================================================
# A secure, isolated Python development environment for AI coding assistants.
#
# BASE IMAGE:  continuumio/miniconda3:latest
# BUILD ARGS:
#   - PYTHON_VERSION: Python version for the sandbox (default: 3.13)
#   - BUILD_TYPE:     Package tier (barebones|basic|ai|full)
#   - INSTALL_LATEX:  Whether to install LaTeX tools (true|false)
#
# SECURITY:
#   - Git is disabled at build time to prevent accidental commits
#   - Runs as non-root 'vscode' user
# ==============================================================================

FROM continuumio/miniconda3:latest

# OCI Image Labels
LABEL org.opencontainers.image.title="Agent Sandbox"
LABEL org.opencontainers.image.description="Secure Python environment for AI coding assistants with Git disabled"
LABEL org.opencontainers.image.version="1.0.0"
LABEL org.opencontainers.image.source="https://github.com/ViolinandFiddle/agent-sandbox"

ARG PYTHON_VERSION=3.13
ARG BUILD_TYPE=basic
ARG INSTALL_LATEX=false
ARG DEBIAN_FRONTEND=noninteractive

# Environment Configuration
ENV CONDA_DIR=/opt/conda
ENV PATH="${CONDA_DIR}/envs/sandbox/bin:${PATH}"
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1

# ==============================================================================
# SYSTEM PACKAGES
# ==============================================================================
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential gcc g++ make cmake \
    git curl wget openssh-client ca-certificates gnupg2 \
    zip unzip tar gzip bzip2 xz-utils \
    vim nano gawk jq htop tree locate dos2unix sudo \
    && rm -rf /var/lib/apt/lists/*

# ==============================================================================
# GIT BLOCKING (Security Layer)
# ==============================================================================
# Replaces the git binary with a blocking script. This prevents AI agents
# from accidentally committing or pushing code from within the container.
# Use git on your HOST machine instead.
RUN mv /usr/bin/git /usr/bin/.git-real \
    && echo '#!/bin/bash\necho "🛑 Git is disabled in this sandbox for security."\necho "   Please use git on your host machine instead."\nexit 1' > /usr/bin/git \
    && chmod +x /usr/bin/git

# ==============================================================================
# USER SETUP (vscode)
# ==============================================================================
# Create a non-root 'vscode' user with UID 1000 for VS Code/Antigravity
ARG USER_UID=1000
ARG USER_GID=1000

RUN groupadd --gid ${USER_GID} vscode \
    && useradd --uid ${USER_UID} --gid ${USER_GID} -m vscode \
    && echo "vscode ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/vscode \
    && chmod 0440 /etc/sudoers.d/vscode \
    && chown -R vscode:vscode ${CONDA_DIR}

# ==============================================================================
# OPTIONAL: LATEX
# ==============================================================================
RUN if [ "$INSTALL_LATEX" = "true" ]; then \
    echo "📦 Installing LaTeX..." && \
    apt-get update && apt-get install -y --no-install-recommends \
    texlive-full latexmk pandoc && \
    rm -rf /var/lib/apt/lists/*; \
    fi

# ==============================================================================
# PYTHON ENVIRONMENT
# ==============================================================================
USER vscode

# Create isolated conda environment
RUN conda create -n sandbox python=${PYTHON_VERSION} -y && conda clean -afy

# PhD Baseline tier (default)
RUN if [ "$BUILD_TYPE" != "barebones" ]; then \
    echo "📦 Installing PhD Baseline packages..." && \
    conda run -n sandbox pip install --no-cache-dir \
    numpy pandas scipy sympy matplotlib seaborn ipympl \
    jupyter jupyterlab ipykernel ipywidgets nbconvert jupyter-book \
    ruff requests tqdm openpyxl tabulate tclab simpy control h5py; \
    fi

# AI tier (adds ML/DL frameworks)
RUN if [ "$BUILD_TYPE" = "ai" ] || [ "$BUILD_TYPE" = "full" ]; then \
    echo "🧠 Installing AI Stack (Part 1: PyTorch)..." && \
    conda run -n sandbox pip install --no-cache-dir --verbose \
    torch torchvision torchaudio; \
    fi

RUN if [ "$BUILD_TYPE" = "ai" ] || [ "$BUILD_TYPE" = "full" ]; then \
    echo "🧠 Installing AI Stack (Part 2: JAX & ML)..." && \
    conda run -n sandbox pip install --no-cache-dir --verbose \
    jax jaxlib scikit-learn networkx statsmodels; \
    fi

RUN if [ "$BUILD_TYPE" = "ai" ] || [ "$BUILD_TYPE" = "full" ]; then \
    echo "🧠 Installing AI Stack (Part 3: Advanced ML)..." && \
    conda run -n sandbox pip install --no-cache-dir --verbose \
    transformers lightning einops; \
    fi

# Full Data Science tier (adds big data tools)
RUN if [ "$BUILD_TYPE" = "full" ]; then \
    echo "📊 Installing Data Science Suite..." && \
    conda install -n sandbox -y \
    dask numba bokeh plotly scikit-image polars pyarrow && \
    conda clean -afy; \
    fi

# Register Jupyter Kernel
RUN if [ "$BUILD_TYPE" != "barebones" ]; then \
    conda run -n sandbox python -m ipykernel install \
    --prefix=${CONDA_DIR}/envs/sandbox \
    --name sandbox \
    --display-name "Python ${PYTHON_VERSION} (Sandbox)"; \
    fi

# Auto-activate sandbox environment for all shell types
RUN echo ". /opt/conda/etc/profile.d/conda.sh && conda activate sandbox" >> /home/vscode/.bashrc && \
    echo ". /opt/conda/etc/profile.d/conda.sh && conda activate sandbox" >> /home/vscode/.bash_profile && \
    echo ". /opt/conda/etc/profile.d/conda.sh && conda activate sandbox" >> /home/vscode/.profile