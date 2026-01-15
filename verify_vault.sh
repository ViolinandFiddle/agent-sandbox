#!/bin/bash
# ==============================================================================
# AGENT SANDBOX - Security Verification Script
# ==============================================================================
# PURPOSE: Verifies the sandbox security mechanisms are active.
#          Run this script INSIDE the container to confirm protection.
#
# CHECKS:
#   1. Git binary is replaced with blocking script
#   2. Sandbox environment is active
#   3. Running as root for simplified container
#
# USAGE: ./verify_vault.sh
# ==============================================================================

set -e

echo ""
echo "================================================================"
echo "  AGENT SANDBOX - Security Verification"
echo "================================================================"
echo ""

PASS_COUNT=0
FAIL_COUNT=0

# Check 1: Git is blocked
echo "🔍 Checking Git blocking mechanism..."
if git status 2>&1 | grep -q "disabled"; then
    echo "   ✅ Git is blocked"
    PASS_COUNT=$((PASS_COUNT + 1))
else
    echo "   ❌ Git is NOT blocked!"
    FAIL_COUNT=$((FAIL_COUNT + 1))
fi

# Check 2: Sandbox environment
echo "🔍 Checking sandbox environment..."
if [ "$SANDBOX_ACTIVE" = "true" ]; then
    echo "   ✅ SANDBOX_ACTIVE=true"
    PASS_COUNT=$((PASS_COUNT + 1))
else
    echo "   ❌ SANDBOX_ACTIVE is not set!"
    FAIL_COUNT=$((FAIL_COUNT + 1))
fi

# Check 3: Running as root (simplified container)
echo "🔍 Checking container user..."
CURRENT_USER=$(whoami)
if [ "$CURRENT_USER" = "root" ]; then
    echo "   ✅ Running as user: root"
    PASS_COUNT=$((PASS_COUNT + 1))
else
    echo "   ⚠️  Running as: $CURRENT_USER (expected: root)"
    FAIL_COUNT=$((FAIL_COUNT + 1))
fi

# Check 4: Python environment
echo "🔍 Checking Python environment..."
if which python | grep -q "sandbox"; then
    PYTHON_VERSION=$(python --version 2>&1)
    echo "   ✅ Sandbox Python: $PYTHON_VERSION"
    PASS_COUNT=$((PASS_COUNT + 1))
else
    echo "   ❌ Sandbox Python not active!"
    FAIL_COUNT=$((FAIL_COUNT + 1))
fi

# Summary
echo ""
echo "================================================================"
if [ $FAIL_COUNT -eq 0 ]; then
    echo "  ✅ All $PASS_COUNT security checks passed!"
    echo "================================================================"
    echo ""
    echo "Your sandbox is secure. Git operations are blocked."
    echo "You may safely enable auto-pilot mode for AI agents."
else
    echo "  ⚠️  $FAIL_COUNT of $((PASS_COUNT + FAIL_COUNT)) checks failed"
    echo "================================================================"
    echo ""
    echo "Please review the failures above and rebuild the container."
    exit 1
fi
echo ""
