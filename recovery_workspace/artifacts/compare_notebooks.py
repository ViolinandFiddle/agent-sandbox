import json


def parse_notebook(filepath):
    with open(filepath, "r") as f:
        nb = json.load(f)

    structure = []
    for i, cell in enumerate(nb["cells"]):
        cell_type = cell["cell_type"]
        source = "".join(cell.get("source", [])).strip()
        structure.append(
            {
                "index": i,
                "type": cell_type,
                "content_preview": source[:100] + "..."
                if len(source) > 100
                else source,
                "full_content": source,
            }
        )
    return structure


ta_guide_path = "/workspaces/agent-sandbox/recovery_workspace/TA_Guide_Homework_1.ipynb"
student_hw_path = "/workspaces/controls-private/assignments/Homework-1.ipynb"

ta_structure = parse_notebook(ta_guide_path)
student_structure = parse_notebook(student_hw_path)

output_md = "# Notebook Comparison\n\n"
output_md += f"TA Guide: {len(ta_structure)} cells\n"
output_md += f"Student HW: {len(student_structure)} cells\n\n"

output_md += "## Cell-by-Cell Comparison\n\n"
output_md += "| Index | TA Type | TA Preview | Student Type | Student Preview |\n"
output_md += "|-------|---------|------------|--------------|-----------------|\n"

max_len = max(len(ta_structure), len(student_structure))

for i in range(max_len):
    ta_cell = ta_structure[i] if i < len(ta_structure) else None
    st_cell = student_structure[i] if i < len(student_structure) else None

    ta_type = ta_cell["type"] if ta_cell else "N/A"
    ta_prev = ta_cell["content_preview"].replace("\n", "<br>") if ta_cell else "N/A"

    st_type = st_cell["type"] if st_cell else "N/A"
    st_prev = st_cell["content_preview"].replace("\n", "<br>") if st_cell else "N/A"

    output_md += f"| {i} | {ta_type} | {ta_prev} | {st_type} | {st_prev} |\n"

with open(
    "/workspaces/agent-sandbox/recovery_workspace/artifacts/comparison_summary.md", "w"
) as f:
    f.write(output_md)

print("Comparison generated.")
