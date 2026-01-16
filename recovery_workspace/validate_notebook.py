import json
import sys


def validate_notebook(filepath):
    print(f"Validating {filepath}...")
    try:
        with open(filepath, "r", encoding="utf-8") as f:
            nb = json.load(f)
    except Exception as e:
        print(f"FATAL: Could not parse notebook JSON: {e}")
        return False

    # 1. Check Root Fields
    required_fields = ["cells", "metadata", "nbformat", "nbformat_minor"]
    for field in required_fields:
        if field not in nb:
            print(f"ERROR: Missing root field '{field}'")
            return False

    # 2. Check Nbformat version
    if nb["nbformat"] != 4:
        print(f"ERROR: Expected nbformat 4, got {nb['nbformat']}")
        return False

    # 3. Recursive Cell Check
    cells = nb["cells"]
    print(f"Found {len(cells)} cells.")
    if len(cells) == 0:
        print("ERROR: Notebook has no cells!")
        return False

    required_keywords = [
        "TA Guide: Homework 1",
        "Exercise 1: Derivation",
        "Exercise 2: Simulation Function",
        "Exercise 3: Verification",
        "Exercise 4: Parameter Estimation",
        "Exercise 5: Uncertainty",
        "Exercise 6: Targeting",
        "Exercise 7: Prediction Uncertainty",
    ]

    found_keywords = {k: False for k in required_keywords}

    for i, cell in enumerate(cells):
        # Basic Cell Structure
        if "cell_type" not in cell or "source" not in cell:
            print(f"ERROR: Malformed cell at index {i}")
            return False

        source_text = "".join(cell["source"])

        # Check Keywords
        for k in required_keywords:
            if k in source_text:
                found_keywords[k] = True

        # Syntax Check (Basic) - Try to compile code cells
        if cell["cell_type"] == "code":
            try:
                compile(source_text, f"cell_{i}", "exec")
            except SyntaxError as e:
                print(f"ERROR: Syntax error in code cell {i}: {e}")
                print(f"Source: {source_text[:50]}...")
                return False

    # 4. Final Keyword Check
    missing = [k for k, v in found_keywords.items() if not v]
    if missing:
        print(f"ERROR: Missing required content sections: {missing}")
        return False

    print("SUCCESS: Notebook structure and basic syntax validation passed.")
    return True


if __name__ == "__main__":
    notebook_path = (
        "/workspaces/agent-sandbox/recovery_workspace/TA_Guide_Homework_1.ipynb"
    )
    if not validate_notebook(notebook_path):
        sys.exit(1)
