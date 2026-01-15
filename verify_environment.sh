#!/bin/bash
# ==============================================================================
# AGENT SANDBOX - Environment Verification Script
# ==============================================================================
# PURPOSE: Validates all environment layers after container build.
#          Run this script INSIDE the container to verify setup.
#
# USAGE: ./verify_environment.sh
# ==============================================================================

set -e

echo ""
echo "================================================================"
echo "  AGENT SANDBOX - Environment Verification"
echo "================================================================"
echo ""

PASS=0
FAIL=0

check() {
    local name="$1"
    shift
    if "$@" >/dev/null 2>&1; then
        echo "✅ $name"
        PASS=$((PASS+1))
        return 0
    else
        echo "❌ $name"
        FAIL=$((FAIL+1))
        return 1
    fi
}

# ==============================================================================
# SECURITY LAYER
# ==============================================================================
echo "=== Security Layer ==="
if git status 2>&1 | grep -q "disabled"; then
    echo "✅ Git blocked"
    PASS=$((PASS+1))
else
    echo "❌ Git NOT blocked!"
    FAIL=$((FAIL+1))
fi

if [ "$SANDBOX_ACTIVE" = "true" ]; then
    echo "✅ SANDBOX_ACTIVE=true"
    PASS=$((PASS+1))
else
    echo "❌ SANDBOX_ACTIVE not set!"
    FAIL=$((FAIL+1))
fi

# ==============================================================================
# SANDBOX ENVIRONMENT
# ==============================================================================
echo ""
echo "=== Sandbox Environment ==="

check "Python available" mamba run -n sandbox python --version

# PhD Baseline packages
echo ""
echo "--- PhD Baseline Packages ---"
mamba run -n sandbox python -c "import numpy; print(f'NumPy {numpy.__version__}')" 2>/dev/null && PASS=$((PASS+1)) || { echo "⏭️ NumPy not installed (barebones tier)"; }
mamba run -n sandbox python -c "import pandas; print(f'Pandas {pandas.__version__}')" 2>/dev/null && PASS=$((PASS+1)) || { echo "⏭️ Pandas not installed"; }
mamba run -n sandbox python -c "import scipy; print(f'SciPy {scipy.__version__}')" 2>/dev/null && PASS=$((PASS+1)) || { echo "⏭️ SciPy not installed"; }
mamba run -n sandbox python -c "import matplotlib; print(f'Matplotlib {matplotlib.__version__}')" 2>/dev/null && PASS=$((PASS+1)) || { echo "⏭️ Matplotlib not installed"; }
mamba run -n sandbox python -c "import jupyter; print('Jupyter OK')" 2>/dev/null && PASS=$((PASS+1)) || { echo "⏭️ Jupyter not installed"; }

# AI Layer packages
echo ""
echo "--- AI Layer (if present) ---"
if mamba run -n sandbox python -c "import torch; print(f'PyTorch {torch.__version__}'); print(f'  CUDA available: {torch.cuda.is_available()}')" 2>/dev/null; then
    PASS=$((PASS+1))
else
    echo "⏭️ PyTorch not installed (basic tier)"
fi

if mamba run -n sandbox python -c "import jax; print(f'JAX {jax.__version__}')" 2>/dev/null; then
    PASS=$((PASS+1))
else
    echo "⏭️ JAX not installed"
fi

if mamba run -n sandbox python -c "import transformers; print(f'Transformers {transformers.__version__}')" 2>/dev/null; then
    PASS=$((PASS+1))
else
    echo "⏭️ Transformers not installed"
fi

# Full Suite packages
echo ""
echo "--- Full Suite (if present) ---"
if mamba run -n sandbox python -c "import polars; print(f'Polars {polars.__version__}')" 2>/dev/null; then
    PASS=$((PASS+1))
else
    echo "⏭️ Polars not installed (not full tier)"
fi

if mamba run -n sandbox python -c "import dask; print(f'Dask {dask.__version__}')" 2>/dev/null; then
    PASS=$((PASS+1))
else
    echo "⏭️ Dask not installed"
fi

# ==============================================================================
# CONTROLS ENVIRONMENT
# ==============================================================================
echo ""
echo "=== Controls Environment ==="

check "Controls Python" mamba run -n controls python --version

if mamba run -n controls python -c "import idaes; print(f'IDAES {idaes.__version__}')" 2>/dev/null; then
    PASS=$((PASS+1))
else
    echo "❌ IDAES-PSE failed to import!"
    FAIL=$((FAIL+1))
fi

if mamba run -n controls python -c "import pyomo.environ; print('Pyomo OK')" 2>/dev/null; then
    PASS=$((PASS+1))
else
    echo "❌ Pyomo failed to import!"
    FAIL=$((FAIL+1))
fi

# ==============================================================================
# JUPYTER KERNELS
# ==============================================================================
echo ""
echo "=== Jupyter Kernels ==="
if jupyter kernelspec list 2>/dev/null | grep -q "sandbox"; then
    echo "✅ Sandbox kernel registered"
    PASS=$((PASS+1))
else
    echo "⏭️ Sandbox kernel not registered (barebones tier)"
fi

if jupyter kernelspec list 2>/dev/null | grep -q "controls"; then
    echo "✅ Controls kernel registered"
    PASS=$((PASS+1))
else
    echo "❌ Controls kernel not registered!"
    FAIL=$((FAIL+1))
fi

# ==============================================================================
# SUMMARY
# ==============================================================================
echo ""
echo "================================================================"
if [ $FAIL -eq 0 ]; then
    echo "  ✅ All $PASS checks passed!"
    echo "================================================================"
    echo ""
    echo "Environment verified. Ready for development."
    exit 0
else
    echo "  ⚠️  $FAIL of $((PASS + FAIL)) checks failed"
    echo "================================================================"
    echo ""
    echo "Please review failures and rebuild if needed."
    exit 1
fi
