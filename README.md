# How-To Labs

Labs that go with the Marbendill how-to videos. Each folder holds everything you need to rebuild one
episode's lab on your own computer, plus a step-by-step guide (its `README.md`) written for beginners.

| Folder | Video | What you build |
|---|---|---|
| [`prompt_injection/`](prompt_injection/README.md) | Episode 2: *I poisoned my own AI assistant with one email (prompt injection)* | An Ubuntu VM (Parallels, VirtualBox or VMware Workstation) running a local AI email assistant, a mail server and an attacker on an isolated Docker network |
| [`hacking_lab/`](hacking_lab/README.md) | Episode 3: *Build a free hacking lab that can't touch your home network* | Four VMs (Kali, Windows 11, an Ubuntu server and a deliberately weak target) on a network cut off from your home and the internet, with snapshots to reset them. Parallels Desktop Pro on a Mac, or VirtualBox on a Windows PC |
| [`linux_shell/`](linux_shell/README.md) | Episode 4: *Dropped into a Linux shell? Your first 10 commands* | The hacking lab's Ubuntu server on its own, cut off from your home and the internet, with a user `lab` to answer five questions with ten commands: where am I, who am I, what is this machine, who else is here, what has it been doing |
| [`ls_alias/`](ls_alias/README.md) | Episode 5: *Is ls really ls? Linux files, commands and a sneaky alias* | The same Ubuntu server, cut off from your home and the internet, with a home folder where `ls` gives two answers: a planted alias hides one file. You find it with `type`, `man`, `alias` and `diff`, then practise `mkdir`, `cp`, `mv`, `rm`, wildcards and links |
| [`log_pipeline/`](log_pipeline/README.md) | Episode 6: *One line of Bash that reads 10,000 log lines* | The same Ubuntu server, cut off from your home and the internet, with a real web server log of 10,116 lines in `lab`'s home folder. You find the one address that made 9,230 of them with `cut`, `sort`, `uniq` and pipes, then practise `>`, `>>`, `2>`, `tee`, Bash's expansions, `Ctrl + R` and `!!`. With the whole hacking lab you can make a log of your own |

Use these labs only on computers you own. Nothing in them is meant to be pointed at real systems.

## License

You're welcome to use these labs to learn, teach and experiment. You just can't make money from them.

- **Code** (scripts, Python, Dockerfiles, compose and autoinstall files, the web app): [PolyForm Noncommercial 1.0.0](LICENSE).
- **Guides and lab content** (the `README.md` guides, sample emails and text files): [CC BY-NC-SA 4.0](LICENSE-docs).
  Credit "Marbendill" and link to the [YouTube channel](https://www.youtube.com/@MarbendillLLC). If you share a changed version, use the same license.

**Instructors** may use these labs in classes, paid or not. Just don't sell the labs themselves or repackage them into a paid product.

Third-party software the labs download (Ollama, Mailpit, Kali, Windows, Ubuntu and others) keeps its own license.
