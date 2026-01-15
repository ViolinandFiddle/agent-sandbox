# ==============================================================================
# AGENT SANDBOX - Dockerfile
# ==============================================================================
# A secure, isolated Python development environment for AI coding assistants.
#
# BASE IMAGE:  condaforge/miniforge3:25.11.0-0
# BUILD ARGS:
#   - PYTHON_VERSION: Python version for the sandbox (default: 3.11)
#   - BUILD_TYPE:     Package tier (barebones|basic|ai|full)
#   - INSTALL_LATEX:  Whether to install LaTeX tools (true|false)
#
# SECURITY:
#   - Git is disabled at build time to prevent accidental commits
#   - Runs as root for simplicity
# ==============================================================================

FROM condaforge/miniforge3:25.11.0-0

# OCI Image Labels
LABEL org.opencontainers.image.title="Agent Sandbox"
LABEL org.opencontainers.image.description="Secure Python environment for AI coding assistants with Git disabled"
LABEL org.opencontainers.image.version="2.0.0"
LABEL org.opencontainers.image.source="https://github.com/ViolinandFiddle/agent-sandbox"

ARG PYTHON_VERSION=3.11
ARG BUILD_TYPE=basic
ARG INSTALL_LATEX=false
ARG DEBIAN_FRONTEND=noninteractive

# Environment Configuration
ENV CONDA_DIR=/opt/conda
ENV PATH="${CONDA_DIR}/envs/sandbox/bin:${PATH}"
ENV PYTHONDONTWRITEBYTECODE=1
ENV PYTHONUNBUFFERED=1
ENV SANDBOX_ACTIVE=true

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
# OPTIONAL: LATEX
# ==============================================================================
RUN if [ "$INSTALL_LATEX" = "true" ]; then \
    echo "📦 Installing LaTeX..." && \
    apt-get update && apt-get install -y --no-install-recommends \
    texlive-full latexmk pandoc && \
    rm -rf /var/lib/apt/lists/*; \
    fi

# ==============================================================================
# COPY ENVIRONMENT FILES
# ==============================================================================
COPY .devcontainer/environments/ /tmp/environments/

# ==============================================================================
# MAMBA CONFIGURATION
# ==============================================================================
RUN conda config --set channel_priority strict --system

# ==============================================================================
# SANDBOX ENVIRONMENT (Layered by BUILD_TYPE)
# ==============================================================================

# Layer 1: Barebones - Python only
RUN echo "📦 Creating sandbox environment with Python ${PYTHON_VERSION}..." && \
    mamba create -n sandbox python=${PYTHON_VERSION} -y && \
    mamba clean -afy

# Layer 2: PhD Baseline packages (if not barebones)
RUN if [ "$BUILD_TYPE" != "barebones" ]; then \
    echo "📦 Installing PhD Baseline packages..." && \
    mamba env update -n sandbox -f /tmp/environments/basic.yml && \
    mamba clean -afy; \
    fi

# Layer 3: AI/ML packages (if ai or full)
RUN if [ "$BUILD_TYPE" = "ai" ] || [ "$BUILD_TYPE" = "full" ]; then \
    echo "🧠 Installing AI Stack (PyTorch, JAX, Transformers)..." && \
    mamba env update -n sandbox -f /tmp/environments/ai.yml && \
    mamba clean -afy; \
    fi

# Layer 4: Full Data Science suite (if full)
RUN if [ "$BUILD_TYPE" = "full" ]; then \
    echo "📊 Installing Data Science Suite..." && \
    mamba env update -n sandbox -f /tmp/environments/full.yml && \
    mamba clean -afy; \
    fi

# Register Jupyter Kernel
RUN if [ "$BUILD_TYPE" != "barebones" ]; then \
    mamba run -n sandbox python -m ipykernel install \
    --prefix=${CONDA_DIR}/envs/sandbox \
    --name sandbox \
    --display-name "Python ${PYTHON_VERSION} (Sandbox)"; \
    fi

# Auto-activate sandbox environment
RUN echo ". /opt/conda/etc/profile.d/conda.sh && conda activate sandbox" >> /root/.bashrc

# ==============================================================================
# SECONDARY ENVIRONMENT: CONTROLS (Python 3.10)
# ==============================================================================

# Create controls environment from YAML
RUN echo "📦 Creating controls environment..." && \
    mamba env create -f /tmp/environments/controls.yml && \
    mamba clean -afy

# Initialize shell for mamba activation
RUN mamba shell init --shell bash --root-prefix=${CONDA_DIR}

# Register controls environment as a Jupyter kernel
RUN ${CONDA_DIR}/envs/controls/bin/python -m ipykernel install \
    --prefix=${CONDA_DIR} \
    --name controls \
    --display-name "Python 3.10 (Controls)" || echo "Warning: Kernel registration failed."

# Cleanup temporary files
RUN rm -rf /tmp/environments/