---
date: 2026-06-20
status:
alias: 
tags: debian, XFCE
---

# custom restore

```
sudo apt install git 

git clone https://github.com/z369369/dotfiles.git .dot
cd ~/.dot
./dot_reset.sh
sudo reboot

./gemini_restore.sh
```