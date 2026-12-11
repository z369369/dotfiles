---
date: 2026-06-20
status:  
alias: 
tags: debian
---

# custom restore

```
cd ~/

sudo apt install git stow rsync
git clone https://github.com/z369369/dotfiles.git .dotfiles
cd ~/.dotfiles
./stow_force_link.sh bash

source ~/.bashrc
./gemini_restore.sh
```