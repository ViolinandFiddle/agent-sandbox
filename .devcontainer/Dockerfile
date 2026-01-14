# ==============================================================================
# AGENT SANDBOX - Dockerfile (2026 Edition)
# ==============================================================================
# BASE: condaforge/miniforge3 (Python 3.13 default)
# ==============================================================================

FROM condaforge/miniforge3:latest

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
    git curl wget openssh-client \
    zip unzip tar gzip bzip2 xz-utils \
    vim nano gawk jq htop tree locate dos2unix sudo \
    && rm -rf /var/lib/apt/lists/*

# ==============================================================================
# USER SETUP (vscode)
# ==============================================================================
# Setup 'vscode' user with passwordless sudo
RUN groupmod -n vscode ubuntu && \
    usermod -l vscode -d /home/vscode -m ubuntu && \
    chown -R vscode:vscode /home/vscode && \
    echo "vscode ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/vscode && \
    chmod 0440 /etc/sudoers.d/vscode && \
    chown -R vscode:vscode ${CONDA_DIR}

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
# PYTHON ENVIRONMENT (Run as User)
# ==============================================================================
USER vscode

# Create isolated environment
RUN mamba create -n sandbox python=${PYTHON_VERSION} -y && mamba clean -afy

# Install Packages
RUN if [ "$BUILD_TYPE" != "barebones" ]; then \
    echo "📦 Installing Engineering Baseline..." && \
    mamba run -n sandbox pip install \
    numpy pandas scipy sympy matplotlib seaborn ipympl \
    jupyter jupyterlab ipykernel ipywidgets nbconvert jupyter-book \
    ruff requests tqdm openpyxl tabulate tclab simpy control h5py; \
    fi

RUN if [ "$BUILD_TYPE" = "ai" ] || [ "$BUILD_TYPE" = "full" ]; then \
    echo "🧠 Installing AI Stack..." && \
    mamba run -n sandbox pip install \
    torch torchvision torchaudio --index-url https://download.pytorch.org/whl/cu124 && \
    mamba run -n sandbox pip install \
    scikit-learn networkx jax jaxlib statsmodels transformers lightning einops; \
    fi

RUN if [ "$BUILD_TYPE" = "full" ]; then \
    echo "🐉 Installing Data Science Suite..." && \
    mamba install -n sandbox -y \
    dask numba bokeh plotly scikit-image polars pyarrow; \
    fi

# Register Kernel
RUN if [ "$BUILD_TYPE" != "barebones" ]; then \
    mamba run -n sandbox python -m ipykernel install \
    --prefix=${CONDA_DIR}/envs/sandbox \
    --name sandbox \
    --display-name "Python ${PYTHON_VERSION} (Sandbox)"; \
    fi

# Auto-activate in shell
RUN echo ". /opt/conda/etc/profile.d/conda.sh" >> /home/vscode/.bashrc && \
    echo "conda activate sandbox" >> /home/vscode/.bashrc

# Switch back to root for final container boot
USER root