# 🛡️ Agent Sandbox

**The safe, isolated playground for AI coding agents.**

> **Status:** Production Ready 🚀  
> **Backend:** Miniforge (Mamba)  
> **Safety:** Git Operations Disabled 🛑

---

## ⚡ Quick Start

**Get running in 30 seconds:**

1.  **Copy** this `agent-sandbox` folder next to your project repositories (see [Folder Structure](#-folder-structure)).
2.  **Run Setup** in the `agent-sandbox` folder to discover your repositories:
    - **Windows:** Right-click `setup.ps1` → **Run with PowerShell**
    - **Mac/Linux:** Run `./setup.sh`
3.  **Open** the `agent-sandbox` folder in **Antigravity**.
4.  **Click "Reopen in Container"** when the notification appears.

The container will auto-configure with these **Production Defaults**:

| Component | Default Version | Reason |
| :--- | :--- | :--- |
| **Python** | `3.13` | Latest stable features |
| **Engine** | `Miniforge` | High-speed `mamba` solver & ToS compliant |
| **Tier** | `PhD Baseline` | Includes `numpy`, `pandas`, `scipy`, `tclab`, `ruff` |

| **Tier** | **Included Libraries** | **Best For** |
| :--- | :--- | :--- |
| **PhD Baseline** | **Core:** `numpy`, `pandas`, `scipy`, `sympy`<br>**Control:** `control`, `tclab`, `simpy`<br>**Plotting:** `matplotlib`, `seaborn`, `ipympl`<br>**Jupyter:** `jupyter`, `jupyterlab`, `ipykernel`, `ipywidgets`, `nbconvert`, `jupyter-book`, `jupyter-resource-usage`, `ipytest`<br>**Tools:** `ruff`, `requests`, `tqdm`, `openpyxl`, `tabulate`, `h5py` | Standard Engineering, Data Analysis, Control Systems |
| **Modern AI** | **Everything in Baseline +**<br>**Deep Learning:** `torch` (CUDA 12.4), `torchvision`, `jax`, `jaxlib`<br>**Ecosystem:** `transformers`, `lightning`, `einops`<br>**ML:** `scikit-learn`, `statsmodels`, `networkx` | Machine Learning, Deep Learning, Neural Networks |
| **Full Data Science** | **Everything in AI +**<br>**Big Data:** `dask`, `polars`, `pyarrow`<br>**Viz:** `plotly`, `bokeh`, `scikit-image`<br>**Performance:** `numba` | Complex Data Viz, Image Processing, High-Performance Computing |
| **Barebones** | **Python Only**<br>*No pre-installed libraries*<br>*No Jupyter kernel registered* | Custom Environments, Manual Control, Minimal Footprint |

---

## 📂 Folder Structure

**CRITICAL**: You must arrange your folders exactly like this for the sandbox to "see" your code:

```text
📁 my-workspace/                ← Parent folder
│
├── 📁 agent-sandbox/           ← THIS FOLDER (The Docker Entrypoint)
│   ├── .devcontainer/
│   ├── setup.ps1
│   └── ...
│
├── 📁 my-repository-1/         ← Your Code (Mounted Read/Write)
│   ├── .git/                   ← HIDDEN inside container 🛑
│   └── src/
│
└── 📁 my-repository-2/         ← Another Repo
    └── ...
```

> **Note:** The sandbox auto-discovers any sibling folders that contain a `.git` directory.

---

## 🛠️ Advanced Configuration

Want to change Python versions or install Deep Learning tools?

**Windows Users:**
1.  Right-click `setup.ps1` → **Run with PowerShell**
2.  Follow the prompts.

**Mac/Linux Users:**
1.  Open a terminal in this folder.
2.  Run `./setup.sh`

**Configuration Options:**

| Option | Choices | Details |
| :--- | :--- | :--- |
| **Python Version** | `3.11`, `3.12`, `3.13` | Choose based on your compatibility needs. |
| **Package Tier** | `PhD Baseline` | Standard Engineering (NumPy, SciPy, Control). |
| | `Modern AI` | Adds **PyTorch (CUDA 12.4)**, **JAX**, Scikit-learn. |
| | `Full Data Science` | Adds Dask, Bokeh, Plotly, Numba (Large image). |
| | `Barebones` | **Minimal**. Python only. Install what you need. |

> **Note**: The Barebones tier provides a clean Python environment with no packages. If you need Jupyter notebooks, install them manually: `pip install jupyter jupyterlab ipykernel`
| **LaTeX Support** | `Yes` / `No` | Adds ~2GB for generating PDF reports from notebooks. |

---

## 💻 Working in the Sandbox

Once the container is running:

1.  Open the file explorer.
2.  You will find your repositories under `/workspaces/`.
3.  **Edit freely!** Your changes are saved to your actual hard drive.

**Safety Check:**
If you try to run `git status` inside the terminal, you should see:
> `fatal: not a git repository (or any of the parent directories): .git`
> *(This means the safety masking is working!)*

---

## ❓ Troubleshooting

**"Folder not found" during build**
*   Ensure `agent-sandbox` is a **sibling** to your repo, not inside it.

**"Permission denied" on scripts**
*   **Mac/Linux:** Run `chmod +x setup.sh`

**Build seems frozen?**
*   First build takes ~5 mins (downloading packages).
*   Subsequent builds are cached (seconds).

**"Conda/Mamba not found"**
*   The environment auto-activates. Try running `bash` to reload the shell.

---

**Maintained for Internal R&D**
*Secure. Fast. Isolated.*
