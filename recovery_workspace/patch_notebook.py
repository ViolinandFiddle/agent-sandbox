import json

notebook_path = "TA_Guide_Homework_1.ipynb"

with open(notebook_path, "r", encoding="utf-8") as f:
    nb = json.load(f)

# 1. Fix Cost Function (Exercise 4)
for cell in nb["cells"]:
    if cell["cell_type"] == "code":
        source = "".join(cell["source"])
        if "def cost_function(params, data_df):" in source:
            print("Found cost_function cell. Patching...")

            new_lines = []
            for line in cell["source"]:
                if "return np.array(residuals)" in line:
                    # Inject regularization logic before return
                    new_lines.append("        # 5. Regularization (Priors)\n")
                    new_lines.append(
                        "        # Add residuals for deviation from nominal values to make system over-determined\n"
                    )
                    new_lines.append("        reg_weight = 0.1 \n")
                    new_lines.append("        if 'x0' in globals():\n")
                    new_lines.append(
                        "            diff = (np.array(params) - np.array(x0)) * reg_weight\n"
                    )
                    new_lines.append("            residuals.extend(diff)\n")
                    new_lines.append("        \n")
                    new_lines.append(line)  # The original return statement
                else:
                    new_lines.append(line)

            cell["source"] = new_lines
            print("Patched cost_function.")
            break

# 2. Fix Typos (Markdown)
# "calculatuons" -> "calculations"
# "ntoebook" -> "notebook"
# "determin" -> "determine"
# "is to" -> "is too"
typo_map = {
    "calculatuons": "calculations",
    "ntoebook": "notebook",
    "determin": "determine",
    "is to": "is too",
}

for cell in nb["cells"]:
    if cell["cell_type"] == "markdown":
        new_source = []
        modified = False
        for line in cell["source"]:
            original_line = line
            for typo, fix in typo_map.items():
                if typo in line:
                    line = line.replace(typo, fix)

            if line != original_line:
                modified = True
            new_source.append(line)

        if modified:
            print("Fixed typos in a markdown cell.")
            cell["source"] = new_source

with open(notebook_path, "w", encoding="utf-8") as f:
    json.dump(nb, f, indent=1)

print("Notebook patching complete.")
