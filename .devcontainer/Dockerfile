# ==============================================================================
# AGENT SANDBOX - Dockerfile
# ==============================================================================
# PURPOSE: This file defines how to build the container environment.
# Think of it as a recipe that tells Docker what to install.
#
# HOW IT WORKS:
# 1. Docker reads this file line by line
# 2. Each line creates a "layer" (like an ingredient in a recipe)
# 3. The result is a complete, isolated computing environment
# 4. Your actual files are NOT copied here - they're mounted later
#
# BUILD OPTIONS:
# This Dockerfile accepts three options (called "build arguments"):
#   - PYTHON_VERSION: Which Python version to install (3.11, 3.12, or 3.13)
#   - BUILD_TYPE: Either "basic" or "ai" (ai includes ML/science packages)
#   - INSTALL_LATEX: Either "true" or "false" (LaTeX is large, ~2GB)
#
# These options are set by the setup.sh script before building.
# ==============================================================================


# ==============================================================================
# BASE IMAGE
# ==============================================================================
# We start from Microsoft's official devcontainer image.
# This gives us a working Ubuntu Linux with basic tools already installed.
# Think of this as the foundation of a house - we build on top of it.

FROM mcr.microsoft.com/devcontainers/base:ubuntu-22.04


# ==============================================================================
# BUILD ARGUMENTS (User Customization Options)
# ==============================================================================
# These are like settings that can be different for each build.
# Users set these values in the setup.sh script, which saves them to config.json.
# The devcontainer.json reads config.json and passes values here.

# Which Python version to install (options: 3.11, 3.12, 3.13)
ARG PYTHON_VERSION=3.13

# Build type: "basic" = minimal Python, "ai" = includes NumPy, SciPy, Pandas, etc.
ARG BUILD_TYPE=basic

# Whether to install LaTeX packages for PDF generation (true/false)
# WARNING: LaTeX adds about 2GB to the image and takes longer to build
ARG INSTALL_LATEX=false

# Conda distribution to install: "miniconda" (default) or "anaconda"
ARG CONDA_DIST=miniconda


# ==============================================================================
# PREVENT INTERACTIVE PROMPTS
# ==============================================================================
# During installation, some packages ask questions (like your timezone).
# This setting tells apt to use defaults and never ask - required for automation.

ARG DEBIAN_FRONTEND=noninteractive


# ==============================================================================
# SECTION 1: ESSENTIAL LINUX TOOLS
# ==============================================================================
# These are basic command-line tools that most developers need.
# They're small and useful, so we always install them.
#
# What each tool does:
#   - build-essential: Compilers for building software (gcc, g++, make)
#   - curl, wget: Download files from the internet
#   - git: Version control (installed but disabled for safety)
#   - vim, nano: Text editors for quick terminal edits
#   - jq: Parse and format JSON files
#   - htop: Monitor system resources (CPU, memory)
#   - tree: Display folder structure visually
#   - zip, unzip, tar: Handle compressed files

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
    less \
    grep \
    sed \
    gawk \
    jq \
    htop \
    tree \
    locate \
    file \
    && rm -rf /var/lib/apt/lists/*
# The last line cleans up temporary files to keep the image size smaller


# ==============================================================================
# SECTION 2: LATEX INSTALLATION (OPTIONAL)
# ==============================================================================
# LaTeX is a typesetting system used for creating professional documents,
# especially scientific papers with equations. It's also used by Jupyter
# notebooks when exporting to PDF.
#
# This section only runs if INSTALL_LATEX=true (set via setup.sh)
#
# WARNING: texlive-full is about 2GB+ and takes 5-10 minutes to download.
# Only install this if you need to export Jupyter notebooks to PDF.

RUN if [ "$INSTALL_LATEX" = "true" ]; then \
        echo "📦 Installing LaTeX packages (this may take a while)..." && \
        apt-get update && apt-get install -y --no-install-recommends \
            texlive-full \
            latexmk \
            pandoc \
        && rm -rf /var/lib/apt/lists/*; \
    else \
        echo "⏭️  Skipping LaTeX installation (INSTALL_LATEX=false)"; \
    fi


# ==============================================================================
# SECTION 3: PYTHON ENVIRONMENT (ANACONDA/MINICONDA)
# ==============================================================================
# We use either Miniconda (lightweight) or Anaconda (full suite).
# Both provide the standard Conda experience.

ENV CONDA_DIR=/opt/conda
ENV PATH="${CONDA_DIR}/bin:${PATH}"

# Download and install the selected distribution
RUN echo "⬇️ Installing ${CONDA_DIST}..." && \
    if [ "$CONDA_DIST" = "anaconda" ]; then \
        # Full Anaconda (~1GB installer, 250+ packages)
        wget --quiet https://repo.anaconda.com/archive/Anaconda3-2024.10-1-Linux-x86_64.sh -O /tmp/conda-install.sh; \
    else \
        # Miniconda (~100MB installer, minimal packages)
        wget --quiet https://repo.anaconda.com/miniconda/Miniconda3-latest-Linux-x86_64.sh -O /tmp/conda-install.sh; \
    fi \
    && bash /tmp/conda-install.sh -b -p ${CONDA_DIR} \
    && rm /tmp/conda-install.sh \
    && conda init bash \
    && conda clean -afy

# Make conda available for all users (not just the installer)
RUN echo ". ${CONDA_DIR}/etc/profile.d/conda.sh" >> /etc/bash.bashrc


# ==============================================================================
# SECTION 4: CREATE PYTHON ENVIRONMENT
# ==============================================================================
# Now we create a conda environment with the user's chosen Python version.
# The environment is named "sandbox" so it's clear this is an isolated space.

RUN conda create -n sandbox python=${PYTHON_VERSION} -y && conda clean -afy


# ==============================================================================
# SECTION 5: INSTALL PYTHON PACKAGES
# ==============================================================================
# This section installs Python packages based on the BUILD_TYPE.
#
# BASIC BUILD: Just the essentials
#   - ipykernel: Allows Jupyter to use this Python environment
#   - pip: Python's package installer
#
# AI BUILD: Full scientific stack for data science and machine learning
#   - numpy: Numerical computing (matrices, arrays)
#   - scipy: Scientific algorithms (statistics, optimization)
#   - pandas: Data manipulation (spreadsheet-like operations)
#   - matplotlib, seaborn: Data visualization (charts, plots)
#   - scikit-learn: Machine learning algorithms
#   - jupyter, jupyterlab: Interactive notebooks

# Install base packages (always needed)
RUN ${CONDA_DIR}/envs/sandbox/bin/pip install ipykernel

# Install AI/Science packages if requested
RUN if [ "$BUILD_TYPE" = "ai" ]; then \
        echo "🧠 Installing AI/Science packages..." && \
        ${CONDA_DIR}/envs/sandbox/bin/pip install \
            numpy \
            scipy \
            pandas \
            matplotlib \
            seaborn \
            scikit-learn \
            jupyter \
            jupyterlab \
            ipywidgets \
            nbconvert; \
    else \
        echo "📦 Basic build - installing minimal packages"; \
    fi


# ==============================================================================
# SECTION 6: REGISTER JUPYTER KERNEL
# ==============================================================================
# A "kernel" is what Jupyter uses to run code.
# This registers our Python environment so it appears in Jupyter's kernel list.
# The display name helps users identify which Python version they're using.

RUN ${CONDA_DIR}/envs/sandbox/bin/python -m ipykernel install \
    --user \
    --name sandbox \
    --display-name "Python ${PYTHON_VERSION} (Sandbox)"


# ==============================================================================
# SECTION 7: AUTO-ACTIVATE ENVIRONMENT
# ==============================================================================
# When you open a terminal in the container, you want the sandbox environment
# to be active automatically. This line adds that to the shell startup script.

RUN echo "conda activate sandbox" >> /etc/bash.bashrc


# ==============================================================================
# FINAL NOTES
# ==============================================================================
# After this Dockerfile builds, you'll have a container with:
#   ✅ Ubuntu Linux operating system
#   ✅ Common development tools (git, vim, etc.)
#   ✅ Python at your chosen version
#   ✅ Optional: Scientific packages (NumPy, Pandas, etc.)
#   ✅ Optional: LaTeX for PDF generation
#
# Your actual code repositories are NOT in this image.
# They are mounted (linked) into the container when it starts.
# This keeps the image reusable and your code on your real hard drive.
# ==============================================================================
