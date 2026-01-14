# ==============================================================================
# AGENT SANDBOX - Dockerfile
# ==============================================================================
# PURPOSE: This file defines how to build the container environment.
#
# BASE IMAGE: condaforge/miniforge3
#   - Pre-installed: Python, Mamba, Conda-Forge
#   - Benefit: Bypasses Anaconda Terms of Service (ToS) issues completely
#   - Benefit: Faster builds with Mamba
# ==============================================================================

FROM condaforge/miniforge3:latest

# ==============================================================================
# BUILD ARGUMENTS
# ==============================================================================
ARG PYTHON_VERSION=3.13
ARG BUILD_TYPE=basic
ARG INSTALL_LATEX=false
ARG DEBIAN_FRONTEND=noninteractive

# ==============================================================================
# ENVIRONMENT VARIABLES
# ==============================================================================
# Ensure the sandbox environment is on the PATH
ENV CONDA_DIR=/opt/conda
ENV PATH="${CONDA_DIR}/envs/sandbox/bin:${PATH}"
# Prevent Python from writing bytecode
ENV PYTHONDONTWRITEBYTECODE=1
# Force Python to flush output immediately (good for logs)
ENV PYTHONUNBUFFERED=1

# ==============================================================================
# SECTION 1: ESSENTIAL LINUX TOOLS
# ==============================================================================
RUN apt-get update && apt-get install -y --no-install-recommends \
    build-essential \
    gcc \
    g++ \
    make \
    cmake \
    git \
    curl \
    wget \
    openssh-client \
    zip \
    unzip \
    tar \
    gzip \
    bzip2 \
    xz-utils \
    vim \
    nano \
    gawk \
    jq \
    htop \
    tree \
    locate \
    && rm -rf /var/lib/apt/lists/*

# ==============================================================================
# SECTION 2: LATEX INSTALLATION (OPTIONAL)
# ==============================================================================
RUN if [ "$INSTALL_LATEX" = "true" ]; then \
    echo "📦 Installing LaTeX packages..." && \
    apt-get update && apt-get install -y --no-install-recommends \
    texlive-full \
    latexmk \
    pandoc \
    && rm -rf /var/lib/apt/lists/*; \
    else \
    echo "⏭️  Skipping LaTeX installation"; \
    fi

# ==============================================================================
# SECTION 3: CREATE PYTHON ENVIRONMENT
# ==============================================================================
# Uses mamba (faster substitute for conda) from conda-forge
RUN mamba create -n sandbox python=${PYTHON_VERSION} -y && mamba clean -afy

# ==============================================================================
# SECTION 4: INSTALL PYTHON PACKAGES
# ==============================================================================
# SHARED BASELINE (PhD Engineering Toolkit)
# (Skipped for "barebones" builds)
RUN if [ "$BUILD_TYPE" != "barebones" ]; then \
    echo "📦 Installing Engineering Baseline packages..." && \
    mamba run -n sandbox pip install \
    # Core Engineering/Science
    numpy \
    pandas \
    scipy \
    sympy \
    matplotlib \
    seaborn \
    # Visualization Frameworks
    ipympl \
    # Jupyter Ecosystem
    jupyter \
    jupyterlab \
    ipykernel \
    ipywidgets \
    nbconvert \
    jupyter-book \
    jupyter-resource-usage \
    ipytest \
    # Modern Tools
    ruff \
    requests \
    tqdm \
    openpyxl \
    tabulate \
    # Domain Specific
    tclab \
    simpy \
    control \
    # Data Formats
    h5py; \
    fi

# AI / ENGINEERING BUILD
RUN if [ "$BUILD_TYPE" = "ai" ] || [ "$BUILD_TYPE" = "full" ]; then \
    echo "🧠 Installing Advanced AI stack..." && \
    mamba run -n sandbox pip install \
    torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu124 && \
    mamba run -n sandbox pip install \
    scikit-learn \
    networkx \
    jax \
    jaxlib \
    statsmodels \
    transformers \
    lightning \
    einops; \
    fi

# FULL ANACONDA BUILD (Installs 'anaconda' metapackage from conda-forge if available, or just large suite)
# Note: 'anaconda' package is typically from defaults. On conda-forge, we use 'anaconda-client' or skip
# to stay pure conda-forge. If user REALLY wants full anaconda, we must enable defaults (risking TOS).
# For safety, we will map "full" to a "data-science-stack" equivalent on conda-forge.
RUN if [ "$BUILD_TYPE" = "full" ]; then \
    echo "🐉 Installing Full Data Science Suite (Conda Forge edition)..." && \
    mamba install -n sandbox -y \
    dask \
    numba \
    bokeh \
    plotly \
    scikit-image \
    polars \
    pyarrow; \
    fi

# ==============================================================================
# SECTION 5: REGISTER JUPYTER KERNEL
# ==============================================================================
RUN mamba run -n sandbox python -m ipykernel install \
    --prefix=${CONDA_DIR}/envs/sandbox \
    --name sandbox \
    --display-name "Python ${PYTHON_VERSION} (Sandbox)"

# ==============================================================================
# SECTION 6: AUTO-ACTIVATE ENVIRONMENT
# ==============================================================================
RUN echo "conda activate sandbox" >> /etc/bash.bashrc

# ==============================================================================
# SECTION 7: USER CONFIGURATION (Non-Root)
# ==============================================================================
# Create a non-root user 'vscode' (standard for devcontainers) if it doesn't exist
# The base image might not have it.
# Ensure vscode user exists (standard for devcontainers)
RUN if ! id -u vscode > /dev/null 2>&1; then \
    echo "Creating vscode user..."; \
    groupadd -f vscode && \
    useradd -m -s /bin/bash -g vscode vscode; \
    else \
    echo "vscode user already exists."; \
    fi

RUN chown -R vscode:vscode ${CONDA_DIR}/envs/sandbox

