---
date: 2023-06-20
status: Complete 
alias: 
tags: Linux
---

# linux custom installation

```
cd ~/

sudo apt install git stow rsync
git clone https://github.com/z369369/dotfiles.git .dotfiles
cd ~/.dotfiles
./stow_force_link.sh bash

cd ~/
./gemini_restore.sh
```