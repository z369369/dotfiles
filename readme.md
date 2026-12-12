---
date: 2026-06-20
status:  
alias: 
tags: debian
---

# custom restore

```
sudo apt install git stow rsync

git clone https://github.com/z369369/dotfiles.git .dot
cd ~/.dot
./01_backup_original.sh

source ~/.bashrc
./gemini_restore.sh
```