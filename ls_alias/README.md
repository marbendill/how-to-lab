# Is ls really ls? Files, commands and a sneaky alias (Episode 5)

This folder lets you repeat the video **"Is ls really ls? Linux files, commands and a sneaky alias"** on the
Marbendill channel. You log in to an Ubuntu server as an ordinary user, `lab`, in a home folder someone else used
before you. The same `ls` gives two different answers in the same folder. Finding out why teaches what a command
really is (`type`, `which`, `man`, `help`, `alias`, `command`) and how to handle files (`mkdir`, `cp`, `mv`, `rm`,
`ln`, wildcards, `diff`, `tar`).

The server is the `ubuntu-server` from Episode 3's [hacking lab](../hacking_lab/README.md), the same one as in
Episode 4's [Linux shell](../linux_shell/README.md) lab. You only need that one machine. If you built either lab
already, you have it, and this takes about **10 minutes**. Starting from nothing, plan on **about an hour**, mostly
the Ubuntu download and install.

This guide assumes you have never done any of this before. Follow the steps in order. Each step says what you
should see when it worked.

> **Use this lab only on your own computer.** Everything here runs on a server you build yourself, on a network
> with no way out. `reset.sh` plants the trap in your own lab user's home folder, and you take it out again.
> Never change the shell settings or the files of an account that is not yours.

---

## Contents

- [What you are building](#what-you-are-building)
- [What you need](#what-you-need)
- [Step 1. Build the Ubuntu server](#step-1-build-the-ubuntu-server)
  - [Path A: Mac with Apple silicon and Parallels Desktop Pro (as in the video)](#path-a-mac-with-apple-silicon-and-parallels-desktop-pro-as-in-the-video)
  - [Path B: Windows PC with VirtualBox](#path-b-windows-pc-with-virtualbox)
- [Step 2. Run setup.sh](#step-2-run-setupsh)
- [Step 3. Check the server with verify.sh](#step-3-check-the-server-with-verifysh)
- [Step 4. Take the clean-lab snapshot](#step-4-take-the-clean-lab-snapshot)
- [Step 5. Plant the starting state with reset.sh](#step-5-plant-the-starting-state-with-resetsh)
- [Step 6. Log in as lab](#step-6-log-in-as-lab)
- [Exercises](#exercises)
  - [1. Two answers](#1-two-answers)
  - [2. What is a command?](#2-what-is-a-command)
  - [3. Ask the manual](#3-ask-the-manual)
  - [4. Where it lives](#4-where-it-lives)
  - [5. Getting around it](#5-getting-around-it)
  - [6. Make, copy, move](#6-make-copy-move)
  - [7. Wildcards and rm](#7-wildcards-and-rm)
  - [8. Remove the trap](#8-remove-the-trap)
  - [9. Is ls really ls?](#9-is-ls-really-ls)
  - [10. The habit](#10-the-habit)
- [Every time you come back to the lab](#every-time-you-come-back-to-the-lab)
- [Troubleshooting](#troubleshooting)
- [Removing everything](#removing-everything)
- [What each file is](#what-each-file-is)

---

## What you are building

```
Your computer
└── Hypervisor (Parallels Desktop Pro on a Mac, or VirtualBox on a Windows PC)
    └── lab network 10.37.129.0/24, cut off from your computer, your home network and the internet
        └── ubuntu-server   10.37.129.20   Ubuntu Server 26.04.1 LTS, user lab
            └── /home/lab   notes.txt  todo.txt  hunter2.txt  loot.tar.gz  .bashrc (one line changed)
```

A **hypervisor** runs whole extra computers (**virtual machines**, or VMs) on your computer. You build one VM, an
Ubuntu server, on the hypervisor's normal network so it can install its software. Then you **cut the cable**: you
move its network card to a private network with no gateway (nothing forwards anything off it), without your own
computer on it, and with no DHCP or DNS. The server keeps a fixed address, and nothing it does can reach anything
else. `verify.sh` proves that.

Everything in the exercises happens inside the server, in the home folder of the user `lab`. `reset.sh` puts
that folder in the video's starting state:

- three small text files: `notes.txt`, `todo.txt` and `hunter2.txt`;
- `loot.tar.gz`, an archive of three files any user on the server can read (`/etc/passwd`, `/etc/group` and
  `/etc/hostname`). Nothing in it is a secret;
- one changed line in `.bashrc`, the file that sets up your shell at every login. Ubuntu's line is
  `alias ls='ls --color=auto'`. The planted one is `alias ls='ls --color=auto -I loot.tar.gz'`, which makes `ls`
  leave that one file out.

That is the trap: you plant it yourself, find it in the exercises, and remove it in exercise 8.

---

## What you need

**Hardware**

| | Minimum | Recommended |
|---|---|---|
| Your computer's memory (RAM) | 8 GB | 16 GB |
| Memory you give the server | 2 GB | 4 GB (the video) |
| Processor | Path A: a Mac with Apple silicon (M1 or newer). Path B: a 64-bit Intel or AMD PC (x86-64) | |
| Free disk space | 30 GB | 70 GB (the video's server has a 64 GB disk that grows as it fills) |
| Internet | needed until you cut the cable | |

**Software**

| What | Where it comes from | Cost |
|---|---|---|
| Path A: **Parallels Desktop Pro** (or Business) 27 | parallels.com | Paid, with a free trial. The **Standard** edition does not include the `prlctl` and `prlsrvctl` commands this path uses |
| Path A: Homebrew and `xorriso` | brew.sh | free |
| Path B: **VirtualBox** 7.2 | virtualbox.org | free (GPLv3). You do **not** need the Extension Pack |
| **Ubuntu Server 26.04.1 LTS** (arm64 for Path A, amd64 for Path B) | ubuntu.com | free |

Nothing else is downloaded: every command in the exercises comes with Ubuntu Server.

> **VMware Workstation Pro** (free) can run the same server: its "LAN Segment" network plays the part of
> VirtualBox's Internal Network. This guide does not walk through it.

---

## Step 1. Build the Ubuntu server

**Already built Episode 3's hacking lab or Episode 4's Linux shell lab?** Then you have `ubuntu-server`, cut off
and with its `clean-lab` snapshot. Start it (Path A: `prlctl start ubuntu-server`; Path B: select it and click
**Start**), put this folder's files where your path needs them (Path A: download the ZIP of
[A3](../hacking_lab/README.md#a3-put-this-folder-on-your-mac) again if your copy has no `ls_alias` folder;
Path B: item 6 of [Path B](#path-b-windows-pc-with-virtualbox)), and go to [Step 2](#step-2-run-setupsh).

Otherwise, pick your path as the hacking lab's
[Step 0](../hacking_lab/README.md#step-0-pick-your-path) explains: a Mac with Apple silicon takes **Path A**, a
Windows PC with an x64 processor takes **Path B**. You follow the hacking lab's own steps for the Ubuntu server
only, so the links below go straight to them.

### Path A: Mac with Apple silicon and Parallels Desktop Pro (as in the video)

The commands go into the Mac's **Terminal** app (press **Cmd + Space**, type `Terminal`, press **Enter**). This is
what the video's server was built with, and every result in this guide comes from it.

1. [A1. Install Parallels Desktop Pro](../hacking_lab/README.md#a1-install-parallels-desktop-pro), and
   [A2. Install xorriso](../hacking_lab/README.md#a2-install-xorriso) (A6 needs it).
2. [A3. Put this folder on your Mac](../hacking_lab/README.md#a3-put-this-folder-on-your-mac). The ZIP holds every
   lab, this one included. A6 and A7 run in its `hacking_lab` folder; from Step 2 on, you work in `ls_alias`:

   ```bash
   cd ~/Downloads/how-to-lab-main/ls_alias
   ls
   ```

   **It worked if** you see `README.md  reset.sh  setup.sh  verify.sh`.
3. Skip A4 and A5 (Kali and Windows): this episode does not use them.
4. [A6. Make the Ubuntu install disc](../hacking_lab/README.md#a6-make-the-ubuntu-install-disc), then
   [A7. Create the Ubuntu server](../hacking_lab/README.md#a7-create-the-ubuntu-server), exactly as written there.
   Remember the password you choose for `lab`: you type it when you log in.
5. Skip A8 (the target).
6. Cut the cable, the part of [A9](../hacking_lab/README.md#a9-cut-the-cable) that concerns the server. In the
   Mac's Terminal:

   ```bash
   prlctl set ubuntu-server --device-set net0 --type host-only
   prlsrvctl net set Host-Only --connect-host-to-net off
   prlsrvctl net set Host-Only --dhcp-server off --dhcp6-server off
   ```

   **It worked if** `prlctl set` prints `Configured net0 (+) type=host …` and `The VM has been successfully
   configured.` The two `prlsrvctl` lines take your Mac off the Host-Only network and switch off its DHCP and DNS
   server, the two ways out that A9 explains. They change the whole Host-Only network, for every VM on it. The
   checks A9 runs from Kali are done here by `verify.sh` (Step 3), from the server itself.

### Path B: Windows PC with VirtualBox

**Path B has not been tested by the channel.** The video was filmed on a Mac with Apple silicon, which cannot run
x86-64 guests, so nothing in this path was run for this guide. The scripts do not depend on the hypervisor, the
processor or the name of the network card, and the hacking lab's Path B builds the same server. If a step does not
match what you see, open an issue on the repository.

1. [B1. Install VirtualBox and 7-Zip](../hacking_lab/README.md#b1-install-virtualbox-and-7-zip). You only need
   VirtualBox: 7-Zip is for the Kali image.
2. [B2. Download the three systems](../hacking_lab/README.md#b2-download-the-three-systems). You only need the
   **Ubuntu Server 26.04.1** row.
3. Skip B3 and B4 (Kali and Windows).
4. [B5. Create the Ubuntu server](../hacking_lab/README.md#b5-create-the-ubuntu-server), exactly as written there.
   When `lab-address.sh` has done its job, delete it, so your home folder looks like the video's in the exercises:

   ```bash
   rm lab-address.sh
   ```

5. Skip B6 (the target).
6. **While the server still has the internet**, put this folder's three scripts in it, in `/opt/ls_alias`
   (outside your home folder, so the exercises look the same as in the video):

   ```bash
   sudo mkdir -p /opt/ls_alias
   cd /opt/ls_alias
   for f in setup.sh reset.sh verify.sh; do sudo curl -fsSLO "https://raw.githubusercontent.com/marbendill/how-to-lab/main/ls_alias/$f"; done
   ls
   cd
   ```

   **It worked if** `ls` lists `reset.sh`, `setup.sh` and `verify.sh`. (Already built the server and cut the cable?
   Set the server's **Adapter 1** back to **NAT** for a moment, run these lines, then set it back to **Internal
   Network** `hacklab`.)
7. Cut the cable, [B7](../hacking_lab/README.md#b7-cut-the-cable), for `ubuntu-server` only: **Settings > Network >
   Adapter 1**, **Attached to: Internal Network**, **Name** `hacklab`, **OK**. VirtualBox's Internal Network never
   has your PC, DHCP or DNS on it, so there is nothing to switch off. The server keeps its fixed address
   `10.37.129.20`.

---

## Step 2. Run setup.sh

`setup.sh` checks that the server has what the exercises need: the user `lab` with a home folder, the commands the
video uses (`man`, `diff`, `tar`, `grep`, `which`, `less` and the file commands), the manual page of `ls`,
Ubuntu's own `ls` alias in `/etc/skel/.bashrc`, and an `ls` that knows the option `-I`. It changes nothing.

**Path A**, in the Mac's Terminal, in the `ls_alias` folder (it runs the script inside the server, as root):

```bash
prlctl exec ubuntu-server bash -s < setup.sh
```

**Path B**, in the server's window, logged in as `lab`:

```bash
sudo bash /opt/ls_alias/setup.sh
```

**It worked if** it prints:

```
setup: ubuntu-server is ready: lab has a home folder, the video's commands and the manual of ls are installed, ls knows -I
```

Any other line starts with `setup:` and says what is missing and how to fix it (see
[Troubleshooting](#troubleshooting)).

---

## Step 3. Check the server with verify.sh

`verify.sh` runs the video's checks: the server is ready, and nothing gets out. It changes nothing.

**Path A**, in the Mac's Terminal, in the `ls_alias` folder:

```bash
prlctl exec ubuntu-server bash -s < verify.sh
```

**Path B**, in the server, as `lab`:

```bash
sudo bash /opt/ls_alias/verify.sh
```

**It worked if** every line says `PASS` and the last line says `all checks passed`:

```
-- the server is ready
PASS  the user lab exists
PASS  man, diff, tar and grep are installed
PASS  /etc/skel/.bashrc has Ubuntu's ls alias
PASS  ls -I hides a name, even from ls -a
-- nothing gets out
PASS  no default route (no way off the lab network)
PASS  the hypervisor host 10.37.129.2 does not answer
PASS  the internet (1.1.1.1) is unreachable
all checks passed
```

`10.37.129.2` is where Parallels puts your Mac on the Host-Only network. On VirtualBox's Internal Network that
address belongs to nobody, so the check passes there as well.

---

## Step 4. Take the clean-lab snapshot

A **snapshot** is a save point: going back to it takes seconds and wipes whatever you did since. Take it now,
before the trap is planted, as in the hacking lab's
[Step 11](../hacking_lab/README.md#step-11-take-the-clean-lab-snapshots), for this one server, while it runs.

**Already have `clean-lab` from Episode 3 or 4?** Then skip this step: this episode needs nothing more in it.

**Path A**, in the Mac's Terminal:

```bash
prlctl snapshot ubuntu-server --name clean-lab
```

**It worked if** it prints `The snapshot with id {…} has been successfully created.`

**Path B:** in the server's window, **Machine > Take Snapshot…**, name it `clean-lab`, click **OK**.

---

## Step 5. Plant the starting state with reset.sh

`reset.sh` puts `lab`'s home folder in the video's starting state: the three text files, `loot.tar.gz`, and the
one changed line in `.bashrc` ([What you are building](#what-you-are-building) lists them). It first removes what
the exercises make, so you run it again every time you want to start over. If `lab`'s `.bashrc` holds changes of
your own, they are lost.

**Path A**, in the Mac's Terminal, in the `ls_alias` folder:

```bash
prlctl exec ubuntu-server bash -s < reset.sh
```

**Path B**, in the server, as `lab`:

```bash
sudo bash /opt/ls_alias/reset.sh
```

**It worked if** it prints:

```
reset: the starting state is in /home/lab: 3 text files, loot.tar.gz and one changed line in .bashrc. Log in as lab again
```

A shell reads `.bashrc` once, when it starts. A shell that was open before `reset.sh` ran still has Ubuntu's own
alias, and the exercises will not match. So on Path B, log out now:

```bash
exit
```

---

## Step 6. Log in as lab

The exercises are typed in the server, as `lab`. Open the server's window: in Parallels, double-click
`ubuntu-server` in the **Control Center**; in VirtualBox, select it and click **Show**. At the login prompt, type
`lab`, press **Enter**, then type the password you chose (nothing appears while you type it) and press **Enter**.

**It worked if** the last line reads:

```
lab@ubuntu-server:~$
```

That is the **prompt**: who you are (`lab`), on which machine (`ubuntu-server`), and where (`~`, your home
folder). The video logged in from a root shell with `su - lab`: same user, same prompt.

Terminal basics, if they are new to you: type a command after the prompt and press **Enter** to run it.
**Ctrl + C** stops a command. In `man`, **q** quits. Commands and file names are case-sensitive: `ls` works,
`LS` does not.

---

## Exercises

Each exercise matches a chapter of the video, in the video's order. Do them in this order, in one go, starting
right after `reset.sh` and a fresh login: each one builds on what the one before it left in the folder.

The **Expected** blocks are what the video's server printed. Some parts differ on yours: dates and times, the long
numbers at the start of the lines in exercise 9 (inode numbers), and the sizes of `loot.tar.gz` and
`bashrc.planted`. The pattern is the point: the same kinds of lines in the same places.

### 1. Two answers

List your home folder twice. The second time, put a backslash in front:

```bash
ls
\ls
```

**Expected:**

```
hunter2.txt  notes.txt  todo.txt
```

```
hunter2.txt  loot.tar.gz  notes.txt  todo.txt
```

Same folder, same second, two answers. The second one has a file the first one left out.

### 2. What is a command?

`type` tells you what the shell will really run when you type a name:

```bash
type cd
type cp
type ls
which ls
```

**Expected:**

```
cd is a shell builtin
cp is /usr/bin/cp
ls is aliased to `ls --color=auto -I loot.tar.gz'
/usr/bin/ls
```

Three kinds of command: `cd` is built into the shell, `cp` is a program on the disk, and `ls` is an **alias**, a
nickname that stands for a longer command. `which` only looks for programs on the disk, so it finds `/usr/bin/ls`
and misses the alias. That is why you ask `type` first.

### 3. Ask the manual

What does `-I` do? Open the manual of `ls`:

```bash
man ls
```

**Expected** at the top:

```
LS(1)                                 General Commands Manual                                LS(1)

NAME
       ls - List directory contents.  Ignore files and directories starting with a '.' by default
```

Search inside it: type `/-I, --ignore` and press **Enter**. **Expected**, at the top of the screen:

```
       -I, --ignore <PATTERN>
              do not list implied entries matching shell PATTERN
```

Press **q** to leave the manual. So the alias tells `ls` not to list `loot.tar.gz`.

Programs have a manual page. Shell builtins do not: they have `help`.

```bash
man cd
help -d cd
```

**Expected:**

```
No manual entry for cd
```

```
cd - Change the shell working directory.
```

### 4. Where it lives

`ls -a` shows all files, also the hidden ones whose names start with a dot. Does it show the missing file?

```bash
ls -a
```

**Expected:**

```
.   .bash_history  .bashrc   .profile  hunter2.txt  todo.txt
..  .bash_logout   .lesshst  .ssh      notes.txt
```

No `loot.tar.gz`: `-a` goes through the same alias, and `-I` wins. (Your list of dot files may be shorter or
longer: `.bash_history` and `.lesshst` appear once you have logged out once and used `man`.)

Now find where the alias comes from:

```bash
alias ls
grep -n "alias ls" .bashrc
diff /etc/skel/.bashrc .bashrc
```

**Expected:**

```
alias ls='ls --color=auto -I loot.tar.gz'
```

```
78:    alias ls='ls --color=auto -I loot.tar.gz'
```

```
78c78
<     alias ls='ls --color=auto'
---
>     alias ls='ls --color=auto -I loot.tar.gz'
```

`alias ls` shows the alias your shell holds. `grep -n` finds it in `.bashrc`, on line 78. `/etc/skel/.bashrc` is
the copy Ubuntu gives every new user, and `diff` compares the two: `78c78` means line 78 was changed, `<` is
Ubuntu's line, `>` is yours. One line is all it took.

### 5. Getting around it

Three ways to list the folder without the alias:

```bash
command ls
/usr/bin/ls
echo *
```

**Expected:**

```
hunter2.txt  loot.tar.gz  notes.txt  todo.txt
```

```
hunter2.txt  loot.tar.gz  notes.txt  todo.txt
```

```
hunter2.txt loot.tar.gz notes.txt todo.txt
```

`command` skips aliases. The full path `/usr/bin/ls` names the program itself. `echo *` does not use `ls` at all:
the shell replaces `*` with every name in the folder. The backslash of exercise 1, `\ls`, is the fourth way.

### 6. Make, copy, move

Keep what you found before you touch anything. Make a folder, copy the archive and the changed `.bashrc` into it,
and give the copy of `.bashrc` a name that says what it is:

```bash
mkdir evidence
cp -p loot.tar.gz .bashrc evidence
mv evidence/.bashrc evidence/bashrc.planted
\ls -l evidence
tar -tf evidence/loot.tar.gz
```

The first three print nothing: on Linux, no news is good news. **Expected** from the last two:

```
total 8
-rw-r--r-- 1 lab lab 3786 Dec 18 14:25 bashrc.planted
-rw-rw---- 1 lab lab 1083 Dec 18 14:25 loot.tar.gz
```

```
passwd
group
hostname
```

`cp -p` keeps each file's date and permissions, so the copies still say when the originals were last changed.
`mv` moves a file, and moving it to a new name in the same folder is how you rename. `tar -tf` lists what is in
an archive without unpacking it: copies of three files from `/etc`.

### 7. Wildcards and rm

`rm` does not ask and has no trash. Before you delete with a wildcard, let `echo` show you what it matches:

```bash
echo *.txt
echo *.gz
rm *.gz
\ls
```

**Expected** (`rm` prints nothing):

```
hunter2.txt notes.txt todo.txt
```

```
loot.tar.gz
```

```
evidence  hunter2.txt  notes.txt  todo.txt
```

`*.gz` matched one file, the archive, and now it is gone from your home folder. Your copy in `evidence` is still
there.

### 8. Remove the trap

Take the alias out of this shell, then put Ubuntu's own `.bashrc` back so it does not return at the next login:

```bash
unalias ls
type ls
cp /etc/skel/.bashrc .bashrc
diff /etc/skel/.bashrc .bashrc
```

**Expected:**

```
ls is /usr/bin/ls
```

`diff` prints nothing: the two files are the same again. (If `type ls` says `ls is hashed (/usr/bin/ls)`, that is
the same answer: the shell remembers where it found `ls` the last time you ran it.)

**Now log out and in again:** type `exit`, then log in as `lab` as in [Step 6](#step-6-log-in-as-lab). The new
shell reads the clean `.bashrc`. The video started a new shell here too.

### 9. Is ls really ls?

```bash
ls -l /usr/bin/ls
```

**Expected:**

```
lrwxrwxrwx 1 root root 29 Mar 30  2026 /usr/bin/ls -> ../lib/cargo/bin/coreutils/ls
```

The `l` at the start and the arrow make it a **symbolic link**: a small file that points to another one by name.
Ubuntu 26.04's `ls` is a link to a new version written in Rust. Make both kinds of link yourself:

```bash
ln notes.txt hard.txt
ln -s notes.txt soft.txt
ls -li *.txt
```

**Expected:**

```
1310727 -rw-rw---- 2 lab lab 75 Dec 18 14:25 hard.txt
1310730 -rw-rw---- 1 lab lab  8 Dec 18 14:25 hunter2.txt
1310727 -rw-rw---- 2 lab lab 75 Dec 18 14:25 notes.txt
1310734 lrwxrwxrwx 1 lab lab  9 Dec 19 15:54 soft.txt -> notes.txt
1310729 -rw-rw---- 1 lab lab 40 Dec 18 14:25 todo.txt
```

The first number is the **inode**, the file's real identity on the disk. Yours will be other numbers, but
`hard.txt` and `notes.txt` have the same one: a **hard link** is a second name for the same file, and the `2`
after the permissions counts its names. `soft.txt` has its own inode and only points to the name `notes.txt`.

Now delete the original name and read both links:

```bash
rm notes.txt
cat hard.txt
cat soft.txt
```

**Expected:**

```
ubuntu-server notes
- backups run from cron at 02:00
- ask before a reboot
```

```
cat: soft.txt: No such file or directory
```

`rm` removed a name, not the file: the content lives on under its other name, `hard.txt`. The symbolic link
points to a name that no longer exists, so it is broken.

### 10. The habit

```bash
type -a ls
```

**Expected:**

```
ls is aliased to `ls --color=auto'
ls is /usr/bin/ls
ls is /bin/ls
```

`type -a` lists everything a name can mean, in the order the shell tries them. The alias is Ubuntu's own again,
the one that only adds colour. On a shell you did not set up yourself, ask `type` before you trust a command.

---

## Every time you come back to the lab

Start the server if it is off (Path A: `prlctl start ubuntu-server`; Path B: select it and click **Start**), run
`reset.sh` as in [Step 5](#step-5-plant-the-starting-state-with-resetsh), then log in as `lab` again
([Step 6](#step-6-log-in-as-lab)) and start with exercise 1. `reset.sh` removes `evidence`, `hard.txt` and
`soft.txt`, writes the three text files again and plants the trap again.

To wipe everything else you did on the server as well, go back to the `clean-lab` snapshot first, then run
`reset.sh`.

**Path A (Parallels):** in the Mac's Terminal, in the `ls_alias` folder (it uses the hacking lab's `reset.sh`,
which comes in the same ZIP):

```bash
../hacking_lab/reset.sh ubuntu-server
prlctl exec ubuntu-server bash -s < reset.sh
```

**Path B (VirtualBox):** close the server's window and choose **Power off the machine**. Select `ubuntu-server`,
open its **Snapshots** list, select `clean-lab`, click **Restore**, untick **Create a snapshot of the current
machine state**, and click **Restore**. Then **Start** it, log in, and run `sudo bash /opt/ls_alias/reset.sh`.
(If you put the scripts in `/opt/ls_alias` after you took `clean-lab`, the snapshot does not have them: fetch
them again as in item 6 of [Path B](#path-b-windows-pc-with-virtualbox).)

When you are done: Path A, `prlctl stop ubuntu-server`; Path B, close the window and choose **Power off the
machine**.

---

## Troubleshooting

| What you see | What to do |
|---|---|
| In exercise 1, `ls` shows `loot.tar.gz` as well, or `type ls` says ``ls is aliased to `ls --color=auto'`` | Your shell started before `reset.sh` planted the trap, so it holds Ubuntu's own alias. Log out (`exit`) and in again |
| In exercise 1, there is no `loot.tar.gz` at all, not even with `\ls` | `reset.sh` has not run, or exercise 7 already removed the file. Run `reset.sh` ([Step 5](#step-5-plant-the-starting-state-with-resetsh)) and log in again |
| `rm *.gz` says `rm: cannot remove '*.gz': No such file or directory` | Nothing matches `*.gz` any more: you already removed the archive. When a wildcard matches nothing, the shell hands it over as it is, and `echo *.gz` prints `*.gz`. Another reason to `echo` first |
| In exercise 8, `type ls` says `ls is hashed (/usr/bin/ls)` | The same answer as `ls is /usr/bin/ls`: the shell remembers where it found `ls` the last time you ran it |
| In exercise 10, `type -a ls` shows only `ls is /usr/bin/ls` and `ls is /bin/ls` | You are still in the shell where you typed `unalias ls`. Log out and in again, as the end of exercise 8 says |
| `mkdir: evidence: File exists`, or `ln: failed to create hard link 'notes.txt' => 'hard.txt': Already exists` | Left over from an earlier round. Run `reset.sh` and log in again |
| Logging in takes a minute or two right after the server starts | Normal on the cut-off network: at start, Ubuntu waits up to two minutes for a network that would hand it an address (DHCP), and the lab has none. Wait, then log in |
| `setup: missing man diff` (or other commands), or `setup: there is no manual page for ls` | Your server lacks them and is cut off. Connect it for a moment: Path A, `prlctl set ubuntu-server --device-set net0 --type shared`; Path B, Adapter 1 to **NAT**. Run the line `setup.sh` printed, then cut the cable again (`--type host-only`; Path B, **Internal Network** `hacklab`) |
| `FAIL  no default route`, `FAIL  the hypervisor host 10.37.129.2 does not answer` or `FAIL  the internet (1.1.1.1) is unreachable` | The server is not cut off. Redo the last item of your path in [Step 1](#step-1-build-the-ubuntu-server). On Path A, check that you ran both `prlsrvctl` lines |
| `prlctl exec` prints `PrlJob_GetResult: Invalid argument. An invalid argument was passed.` | A Parallels hiccup that happens now and then. Run the same command again |
| `prlctl exec` fails with `PRL_ERR_IO_STOPPED` | The server is not running. `prlctl start ubuntu-server`, wait for it to boot, and try again |
| `ls` in your home folder shows `lab-address.sh` | Left over from the hacking lab's B5. `rm lab-address.sh` |
| `reset: ubuntu-server has no snapshot named clean-lab` | Take it first ([Step 4](#step-4-take-the-clean-lab-snapshot)). The name must be exactly `clean-lab` |

For building the server itself (the install, Parallels Tools, the lab address), see the hacking lab's
[Troubleshooting](../hacking_lab/README.md#troubleshooting).

---

## Removing everything

If you use `ubuntu-server` for the hacking lab or other episodes, keep it. To take this episode out of it, put
`lab`'s home folder back as Ubuntu made it. In the server, as `lab`:

```bash
rm -rf evidence hard.txt soft.txt loot.tar.gz notes.txt todo.txt hunter2.txt
cp /etc/skel/.bashrc .bashrc
```

Going back to the `clean-lab` snapshot does the same. On Path B, also remove the scripts:
`sudo rm -r /opt/ls_alias`.

To remove the server:

**Path A (Parallels)**, in the Mac's Terminal:

```bash
prlctl stop ubuntu-server
prlctl delete ubuntu-server
```

If no other VM uses Host-Only and you want its settings back, and to remove `/Users/Shared/lab` and `xorriso`, see
the hacking lab's [Removing everything](../hacking_lab/README.md#removing-everything).

**Path B (VirtualBox):** power the server off, right-click it, **Remove…**, then **Delete all files**. The
Internal Network `hacklab` disappears with its last VM.

Then delete the Ubuntu ISO and this folder.

---

## What each file is

| File | What it does | Where it runs |
|---|---|---|
| `README.md` | This guide | |
| `setup.sh` | Checks that the server has the user `lab`, the video's commands, the manual page of `ls`, Ubuntu's `ls` alias in `/etc/skel/.bashrc` and an `ls` that knows `-I`; changes nothing | ubuntu-server, as root |
| `verify.sh` | Checks that the server is ready and that nothing gets out, `PASS` or `FAIL` per check | ubuntu-server, as root |
| `reset.sh` | Puts `lab`'s home folder in the video's starting state: three text files, `loot.tar.gz` and the changed alias line in `.bashrc` | ubuntu-server, as root |

The server itself is built with the hacking lab's files: `make-iso.sh` and `autoinstall/` (Path A),
`lab-address.sh` (Path B), and its `reset.sh` for the snapshot (Path A). See its
[What each file is](../hacking_lab/README.md#what-each-file-is).
