# 🛡️ Agent Sandbox

**Protect your code repositories from AI agents while still allowing file editing.**

> **What is this?**  
> A reusable container setup that lets AI coding assistants (like Antigravity, Cursor, or Copilot) edit your files **without** being able to push to Git or access your version control history.

---

## 📖 Table of Contents

1. [What Problem Does This Solve?](#-what-problem-does-this-solve)
2. [How Does It Work?](#-how-does-it-work)
3. [Prerequisites](#-prerequisites)
4. [Folder Structure](#-folder-structure)
5. [Setup Guide](#-setup-guide)
6. [Launching the Container](#-launching-the-container)
7. [Working Inside the Sandbox](#-working-inside-the-sandbox)
8. [Shutting Down Safely](#-shutting-down-safely)
9. [Configuring AI Agents Safely](#-configuring-ai-agents-safely)
10. [Troubleshooting](#-troubleshooting)
11. [FAQ](#-faq)

---

## 🎯 What Problem Does This Solve?

When using AI coding assistants, you might worry about:
- 🔴 **Accidental commits** - The AI might commit experimental or broken code
- 🔴 **Unwanted pushes** - Code could be pushed to your repository without review
- 🔴 **History access** - The AI can see your full git history and any sensitive data

**Agent Sandbox solves these by:**
- ✅ **Masking `.git` folders** - Git commands find no repository
- ✅ **Preserving file access** - Your actual files are still editable
- ✅ **Running in isolation** - The container is separate from your host system

---

## ⚙️ How Does It Work?

```
┌─────────────────────────────────────────────────────────────────────┐
│  YOUR COMPUTER (Host Machine)                                       │
│                                                                     │
│  📁 my-projects/                                                    │
│  ├── 📁 agent-sandbox/     ← Open this in Antigravity              │
│  ├── 📁 my-repo-1/         ← Your git repository                   │
│  ├── 📁 my-repo-2/         ← Another repository                    │
│  └── 📁 private-code/      ← More repositories...                  │
│                                                                     │
└────────────────────────┬────────────────────────────────────────────┘
                         │
                         │ Container starts...
                         ▼
┌─────────────────────────────────────────────────────────────────────┐
│  DOCKER CONTAINER (Isolated Sandbox)                                │
│                                                                     │
│  📁 /workspaces/                                                    │
│  ├── 📁 agent-sandbox/     ← Configuration files                   │
│  ├── 📁 my-repo-1/         ← Mounted (files accessible)            │
│  │   └── 📁 .git/          ← MASKED (empty, git can't see it)     │
│  ├── 📁 my-repo-2/         ← Mounted (files accessible)            │
│  │   └── 📁 .git/          ← MASKED (empty)                       │
│  └── 📁 private-code/      ← Mounted (files accessible)            │
│      └── 📁 .git/          ← MASKED (empty)                       │
│                                                                     │
│  Result: AI can edit files ✓  but cannot use git ✗                 │
│                                                                     │
└─────────────────────────────────────────────────────────────────────┘
```

**Technical Details:**
1. Your repositories are "bind-mounted" into the container (linked, not copied)
2. A `tmpfs` (temporary RAM filesystem) is mounted over each `.git` folder
3. Git commands see empty `.git` folders and fail gracefully
4. File changes go through to your real files on disk

---

## 📋 Prerequisites

Before using Agent Sandbox, you need:

### 1. Docker Desktop

Docker is the software that runs containers. Install it first:

| Operating System | Download Link |
|------------------|---------------|
| **Windows 10/11** | [Download Docker Desktop](https://www.docker.com/products/docker-desktop/) |
| **macOS** | [Download Docker Desktop](https://www.docker.com/products/docker-desktop/) |
| **Linux** | [Install Docker Engine](https://docs.docker.com/engine/install/) |

**After installing Docker Desktop:**
1. Open Docker Desktop
2. Wait for it to fully start (the whale icon stops animating)
3. Keep it running in the background

> **Windows Users:** Enable WSL 2 when prompted during installation.  
> This is required for best performance.

### 2. Antigravity IDE (or VS Code)

You need an IDE that supports Dev Containers:
- **Antigravity IDE** (Recommended)
- **VS Code** with the **Dev Containers** extension installed

**For Antigravity:**
- Dev containers are built-in (no extension needed)

**For VS Code:**
- Install the "Dev Containers" extension (ms-vscode-remote.remote-containers)

---

## ⚡ Configuration: How to Start

There are two ways to configure the sandbox:

### Option A: One-Click Default (Fastest) 🚀
Just open the folder and click **"Reopen in Container"**. The setup will automatically run with these safe defaults:

| Setting | Default Value | Notes |
|---------|---------------|-------|
| **Python** | `3.13` | Latest version |
| **Distribution** | `Miniconda` | Fast, lightweight |
| **Build Type** | `Basic` | Python + pip + ipykernel |
| **LaTeX** | `No` | Saving 2GB of space |

### Option B: Custom Setup (Flexible) 🛠️
If you need a specific Python version (e.g. 3.11) or the full AI stack:

1. **Don't** click "Reopen in Container" yet.
2. **Run the setup script manually** on your host machine:
   - **Windows:** Right-click `setup.ps1` > Run with PowerShell
   - **Mac/Linux:** Open terminal and run `./setup.sh`
3. Answer the prompts to customize your environment.
4. **Then** click "Reopen in Container". The automation will detect your saved config and use it!

---

## 📁 Folder Structure

Your project folder must be organized like this:

```
📁 my-projects/                    ← Parent folder (any name)
│
├── 📁 agent-sandbox/              ← THIS FOLDER (clone from GitHub)
│   ├── 📁 .devcontainer/          ← Container configuration
│   │   ├── devcontainer.json      ← Main config file
│   │   ├── Dockerfile             ← Container build recipe
│   │   └── post-create.sh         ← Setup script
│   ├── setup.sh                   ← Interactive setup (Linux/Mac)
│   ├── setup.ps1                  ← Interactive setup (Windows)
│   └── README.md                  ← This file
│
├── 📁 your-repo-1/                ← Your git repository
│   ├── .git/                      ← Will be masked in container
│   └── (your files)
│
├── 📁 your-repo-2/                ← Another repository
│   ├── .git/
│   └── (your files)
│
└── 📁 any-other-repos/            ← As many as you need
    └── ...
```

**Important Rules:**
- ✅ `agent-sandbox` must be **next to** your repositories (same parent folder)
- ✅ Repositories must have a `.git` folder to be detected
- ❌ Don't put `agent-sandbox` inside a repository
- ❌ Don't put repositories inside `agent-sandbox`

---

## 🚀 Setup Guide

### Step 1: Get Agent Sandbox

Copy the entire `agent-sandbox` folder next to your repositories.

### Step 2: Arrange Your Repositories

Make sure your repositories are in the same parent folder:
```
📁 projects/
├── 📁 agent-sandbox/    ← The sandbox folder
├── 📁 my-website/       ← Your repo 1
└── 📁 my-api/           ← Your repo 2
```

### Step 3: Open in Antigravity

1. Open Antigravity (or VS Code)
2. Click **File > Open Folder**
3. Navigate to and select the `agent-sandbox` folder
4. Click **Open**

### Step 4: Reopen in Container

Antigravity will detect the `.devcontainer` folder and show a notification:

```
┌─────────────────────────────────────────────────────────┐
│  Folder contains a Dev Container configuration file.   │
│                                                         │
│  [Reopen in Container]    [Don't Show Again]           │
└─────────────────────────────────────────────────────────┘
```

Click **"Reopen in Container"**

### Step 5: Answer Setup Questions

The first time you open, a setup wizard will ask:

1. **Python Version** - Choose 3.11, 3.12, or 3.13
2. **Build Type** - Basic (minimal) or AI/Science (full stack)
3. **LaTeX** - Yes or No (for PDF export capability)

Your choices are saved and won't be asked again.

### Step 6: Wait for Build

The container will build. This takes:
- **First time:** 3-15 minutes (depending on options)
- **Subsequent times:** 10-30 seconds (cached)

You'll see progress in the terminal. Wait for "Build successful!"

---

## 🖥️ Launching the Container

After the first setup, launching is simpler:

### Quick Launch (After First Setup)

1. **Make sure Docker Desktop is running** (check for whale icon in taskbar)
2. Open Antigravity
3. Open the `agent-sandbox` folder
4. Click "Reopen in Container" if prompted
5. Wait for container to start (~30 seconds)

### Opening the Workspace

Once inside the container:

1. Look for `workspace.code-workspace` in the file explorer
2. Click on it, or use **File > Open Workspace from File...**
3. Select `workspace.code-workspace`
4. All your sandboxed repositories will appear in the sidebar!

---

## 💻 Working Inside the Sandbox

### What You CAN Do ✓

| Action | Works? | Notes |
|--------|--------|-------|
| Edit files | ✅ Yes | Changes save to your real files |
| Create new files | ✅ Yes | Created in your real repository |
| Delete files | ✅ Yes | ⚠️ Be careful! |
| Run Python scripts | ✅ Yes | Uses the container's Python |
| Use Jupyter notebooks | ✅ Yes | Kernel is pre-configured |
| Install pip packages | ✅ Yes | Only in container (won't affect host) |
| Use the terminal | ✅ Yes | Runs inside container |

### What You CANNOT Do ✗

| Action | Works? | Why? |
|--------|--------|------|
| `git status` | ❌ No | .git is masked |
| `git commit` | ❌ No | No repository detected |
| `git push` | ❌ No | Nothing to push |
| `git pull` | ❌ No | No remote configured |
| View git history | ❌ No | History is hidden |

### Best Practices

1. **Save frequently** - Auto-save is enabled, but save important work manually
2. **Review changes on host** - After closing container, use git on your computer to review
3. **Don't run untrusted code** - The sandbox isolates git, not everything
4. **Close when done** - Free up Docker resources

---

## 🛑 Shutting Down Safely

### Method 1: Close via Command Palette

1. Press `Ctrl+Shift+P` (or `Cmd+Shift+P` on Mac)
2. Type "Dev Containers: Reopen Folder Locally"
3. Press Enter
4. You're back on your host machine

### Method 2: Close the Window

1. Simply close the Antigravity window
2. The container will stop automatically

### Method 3: Stop via Docker Desktop

1. Open Docker Desktop
2. Find "agent-sandbox" in the Containers list
3. Click the Stop button (■)

### After Closing

Your file changes are **already saved** to your real repositories.  
Now you can use git normally on your host machine:

```bash
cd my-repo
git status          # See what changed
git diff            # Review changes
git add .           # Stage changes
git commit -m "..."  # Commit when ready
git push            # Push when reviewed
```

---

## 🤖 Configuring AI Agents Safely

If you're using AI coding assistants, here are additional safety tips:

### In Antigravity

Antigravity's AI assistant respects the sandbox. Additional protections:

1. **Review agent suggestions** before accepting
2. **Set file restrictions** in Antigravity settings:
   - Settings > AI > Restrict file access
3. **Use approval mode** for destructive operations

### In Other AI Tools

For tools like GitHub Copilot, Cursor, etc.:

1. **Disable git integration** in the tool's settings
2. **Review all AI-generated code** before saving
3. **Never auto-approve** file deletions or mass changes

### Maximum Isolation (Optional)

For extremely sensitive work, uncomment these lines in `devcontainer.json`:

```json
"runArgs": [
    "--network=none",              // No internet access
    "--cap-drop=ALL",              // Drop all capabilities
    "--security-opt=no-new-privileges"
]
```

This completely blocks:
- Network access (no API calls, no internet)
- Privilege escalation
- System-level operations

---

## 🔧 Troubleshooting

### Container Won't Start

**Problem:** "Cannot connect to Docker daemon"

**Solution:**
1. Open Docker Desktop
2. Wait for it to fully start
3. Try again

---

**Problem:** "Folder not found" during build

**Solution:**
1. Make sure `agent-sandbox` is next to your repositories
2. Check folder structure matches the diagram above

---

### Git Still Works? (It Shouldn't)

**Problem:** Git commands work inside container

**Solution:**
1. Check if `.git` exists: `ls -la /workspaces/my-repo/.git`
2. It should be empty or show only `.` and `..`
3. If files exist, the mount failed - rebuild container

---

### Extensions Not Installing

**Problem:** Python extension not available

**Solution:**
1. Open Extensions panel (Ctrl+Shift+X)
2. Search for "Python"
3. Install it manually
4. Reload the window

---

### Container Uses Too Much Disk Space

**Problem:** Docker using many GB of space

**Solution:**
```bash
# In a terminal on your HOST (not in container):
docker image prune
```

⚠️ This removes dangling images. If you want to remove ALL unused images (including ones not currently running), you can use `docker system prune -a` - but be careful as this will delete cached images for other projects too.

---

### Changes Not Saving

**Problem:** File changes disappear

**Solution:**
1. Check you're editing files in `/workspaces/your-repo/`
2. NOT in `/workspaces/agent-sandbox/`
3. Files in agent-sandbox are saved, but config files aren't your code

---

### Python/Conda Environment Issues

**Problem:** Wrong Python version or packages missing

**Solution:**
1. Delete `config.json` in agent-sandbox folder
2. Rebuild the container (Ctrl+Shift+P > "Rebuild Container")
3. Choose correct options when prompted

---

## ❓ FAQ

### Q: Are my files copied into the container?

**No.** Files are "mounted" (linked), not copied. Changes happen directly on your disk.

---

### Q: What happens if the container crashes?

Your files are safe. They're on your real disk, not in the container.

---

### Q: Can the AI access my other files?

Only files in repositories next to `agent-sandbox`. The AI cannot access other parts of your computer.

---

### Q: Does this work with GitHub Codespaces?

Not directly. Codespaces uses its own container setup. This is for local Docker.

---

### Q: Can I use this with multiple projects?

Yes! Create separate folders:
```
📁 project-a/
├── agent-sandbox/
├── repo-1/
└── repo-2/

📁 project-b/
├── agent-sandbox/
├── repo-3/
└── repo-4/
```

---

### Q: How do I update the sandbox?

**On your host machine** (not inside the container):
```bash
cd agent-sandbox
git pull
```
Then rebuild the container in Antigravity.

---

## 📄 License

MIT License - Use freely, modify as needed.

---

## 🙏 Credits

Created to protect developers from AI agent mishaps while preserving productivity.

If you find issues or have suggestions, please open a GitHub issue!
