import json

# Read the notebook
nb_path = "/workspaces/agent-sandbox/recovery_workspace/TA_Guide_Homework_1.ipynb"
with open(nb_path, "r", encoding="utf-8") as f:
    nb = json.load(f)

# Extract code cells
code_source = ""
for cell in nb["cells"]:
    if cell["cell_type"] == "code":
        # Comment out magic commands (e.g. %matplotlib inline)
        source = "".join(cell["source"])
        lines = source.split("\n")
        clean_lines = []
        for line in lines:
            if line.strip().startswith("%") or line.strip().startswith("!"):
                clean_lines.append(f"# {line}")
            else:
                clean_lines.append(line)
        code_source += "\n".join(clean_lines) + "\n\n"

# Add a matplotlib backend config to avoid display errors in headless environment
header = "import matplotlib\nmatplotlib.use('Agg')\n"
code_source = header + code_source

# Write to python file
py_path = "/workspaces/agent-sandbox/recovery_workspace/verify_runtime.py"
with open(py_path, "w", encoding="utf-8") as f:
    f.write(code_source)

print(f"Extracted code to {py_path}. Running verification...")
