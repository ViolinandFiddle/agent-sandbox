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
# These variables configure Python and Conda behavior inside the container

# Ensure the sandbox environment is on the PATH
ENV CONDA_DIR=/opt/conda
ENV PATH="${CONDA_DIR}/envs/sandbox/bin:${PATH}"

# Prevent Python from writing bytecode (.pyc files)
# WHY: Reduces disk usage and prevents permission issues with mounted volumes
ENV PYTHONDONTWRITEBYTECODE=1

# Force Python to flush output immediately (unbuffered)
# WHY: Ensures logs appear in real-time (critical for debugging in containers)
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
    dos2unix \
    sudo \
    && rm -rf /var/lib/apt/lists/*

# ==============================================================================
# SECTION 2: USER CONFIGURATION (Setup early for permissions)
# ==============================================================================
# ELI5: Docker images start as "root" (administrator). But we want to run as
# a normal user (vscode) for security. However, only root can install packages.
#
# STRATEGY:
#   1. Start as ROOT → Install system packages (apt, etc.)
#   2. Switch to VSCODE → Install user packages (conda, pip)
#   3. Switch back to ROOT → Let VS Code handle the final user switch
#
# WHY: This gives us the best of both worlds:
#   - System packages are installed globally (need root)
#   - Python packages are owned by vscode (no permission issues)
#   - VS Code automatically becomes vscode user when it connects

# The base image has an 'ubuntu' user with UID 1000.
# We rename it to 'vscode' to match dev container standards and host UIDs.
RUN groupmod -n vscode ubuntu && \
    usermod -l vscode -d /home/vscode -m ubuntu && \
    chown -R vscode:vscode /home/vscode

# Allow passwordless sudo for vscode user
# WHY: Allows the user to install packages inside the container if needed
RUN echo "vscode ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/vscode \
    && chmod 0440 /etc/sudoers.d/vscode

# Grant user ownership of Conda directory for writing environments
# WHY: Without this, conda/mamba can't create or modify environments as vscode
RUN chown -R vscode:vscode ${CONDA_DIR}

# ==============================================================================
# SECTION 3: LATEX INSTALLATION (OPTIONAL - Requires Root)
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
# SECTION 4: CREATE PYTHON ENVIRONMENT (As User)
# ==============================================================================
# Switch to vscode user to avoid permission issues
# WHY: If we create the environment as root, vscode won't be able to modify it
USER vscode

# Uses mamba (faster substitute for conda) from conda-forge
# The -afy flags: (a)ll unused packages, (f)orce, (y)es to prompts
# WHY: Removes cached packages and indexes to minimize Docker image size
RUN mamba create -n sandbox python=${PYTHON_VERSION} -y && mamba clean -afy

# ==============================================================================
# SECTION 5: INSTALL PYTHON PACKAGES (As User)
# ==============================================================================
# SHARED BASELINE (PhD Engineering Toolkit)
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

# FULL ANACONDA BUILD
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
# SECTION 6: REGISTER JUPYTER KERNEL & CONFIG
# ==============================================================================
# Skip kernel registration for barebones (ipykernel not installed)
# For all other tiers, register the sandbox environment as a Jupyter kernel
RUN if [ "$BUILD_TYPE" != "barebones" ]; then \
    mamba run -n sandbox python -m ipykernel install \
    --prefix=${CONDA_DIR}/envs/sandbox \
    --name sandbox \
    --display-name "Python ${PYTHON_VERSION} (Sandbox)"; \
    fi

# Start in the sandbox environment automatically
RUN echo ". /opt/conda/etc/profile.d/conda.sh" >> /home/vscode/.bashrc && \
    echo "conda activate sandbox" >> /home/vscode/.bashrc

# IMPORTANT: Always end devcontainer Dockerfiles as ROOT.
# WHY: VS Code's "remoteUser" setting handles the automatic switch to vscode.
#      If we end as vscode, certain setup commands in devcontainer.json may fail.
#      Dev containers expect to start as root, then switch to remoteUser.
USER root

