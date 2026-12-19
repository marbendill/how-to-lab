# Linux shell: your first 10 commands (Episode 4)

This folder lets you repeat the video **"Dropped into a Linux shell? Your first 10 commands"** on the Marbendill
channel. You land on an Ubuntu server as an ordinary user, `lab`, and answer five questions with ten commands
(`sudo`, `pwd`, `ls`, `cd`, `id`, `cat`, `hostnamectl`, `file`, `less` and `tail`): where am I, who am I, what is
this machine, who else is here, and what has it been doing.

The server is the `ubuntu-server` from Episode 3's [hacking lab](../hacking_lab/README.md). You only need that one
machine: no Kali, no Windows, no target. If you built the hacking lab already, you have it, and this takes about
**15 minutes**. Starting from nothing, plan on **about an hour**, mostly the Ubuntu download and install.

This guide assumes you have never done any of this before. Follow the steps in order. Each step says what you
should see when it worked.

> **Use this lab only on your own computer.** Everything here runs on a server you build yourself, on a network
> with no way out. Never try these commands, or the wrong-password trick in the first exercise, on a machine you
> do not own or have permission to test.

---

## Contents

- [What you are building](#what-you-are-building)
- [What you need](#what-you-need)
- [Step 1. Build the Ubuntu server](#step-1-build-the-ubuntu-server)
  - [Path A: Mac with Apple silicon and Parallels Desktop Pro (as in the video)](#path-a-mac-with-apple-silicon-and-parallels-desktop-pro-as-in-the-video)
  - [Path B: Windows PC with VirtualBox](#path-b-windows-pc-with-virtualbox)
- [Step 2. Run setup.sh](#step-2-run-setupsh)
- [Step 3. Check the server with verify.sh](#step-3-check-the-server-with-verifysh)
- [Step 4. Start fresh with reset.sh](#step-4-start-fresh-with-resetsh)
- [Step 5. Take the clean-lab snapshot](#step-5-take-the-clean-lab-snapshot)
- [Step 6. Log in as lab](#step-6-log-in-as-lab)
- [Exercises](#exercises)
  - [1. Landed on a server](#1-landed-on-a-server)
  - [2. Where am I?](#2-where-am-i)
  - [3. Who am I?](#3-who-am-i)
  - [4. What is this machine?](#4-what-is-this-machine)
  - [5. Who else is here?](#5-who-else-is-here)
  - [6. What has it been doing?](#6-what-has-it-been-doing)
  - [7. One more thing](#7-one-more-thing)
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
```

A **hypervisor** runs whole extra computers (**virtual machines**, or VMs) on your computer. You build one VM, an
Ubuntu server, on the hypervisor's normal network so it can install its software. Then you **cut the cable**: you
move its network card to a private network with no gateway (nothing forwards anything off it), without your own
computer on it, and with no DHCP or DNS. The server keeps a fixed address, and nothing it does can reach anything
else. `verify.sh` proves that.

Everything in the exercises happens inside the server, as the user `lab`: an ordinary account, in the groups
`adm` (it can read the system logs) and `sudo` (it can run commands as root with its password), as Ubuntu makes
the first user. `setup.sh` makes sure of that.

Last, you take a **snapshot** called `clean-lab`: a save point. Going back to it takes seconds and wipes whatever
the exercises left behind, including the lines your logins add to the logs.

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

**Already built Episode 3's hacking lab?** Then you have `ubuntu-server`, cut off and with its `clean-lab`
snapshot. Start it (Path A: `prlctl start ubuntu-server`; Path B: select it and click **Start**), put this
folder's files where your path needs them (Path A: download the ZIP of
[A3](../hacking_lab/README.md#a3-put-this-folder-on-your-mac) again if your copy has no `linux_shell` folder;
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
   lab, this one included. A6 and A7 run in its `hacking_lab` folder; from Step 2 on, you work in `linux_shell`:

   ```bash
   cd ~/Downloads/how-to-lab-main/linux_shell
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
6. **While the server still has the internet**, put this folder's three scripts in it, in `/opt/linux_shell`
   (outside your home folder, so the exercises look the same as in the video):

   ```bash
   sudo mkdir -p /opt/linux_shell
   cd /opt/linux_shell
   for f in setup.sh reset.sh verify.sh; do sudo curl -fsSLO "https://raw.githubusercontent.com/marbendill/how-to-lab/main/linux_shell/$f"; done
   ls
   cd
   ```

   **It worked if** `ls` lists `reset.sh`, `setup.sh` and `verify.sh`. (Already built the hacking lab and cut the cable?
   Set the server's **Adapter 1** back to **NAT** for a moment, run these lines, then set it back to **Internal
   Network** `hacklab`.)
7. Cut the cable, [B7](../hacking_lab/README.md#b7-cut-the-cable), for `ubuntu-server` only: **Settings > Network >
   Adapter 1**, **Attached to: Internal Network**, **Name** `hacklab`, **OK**. VirtualBox's Internal Network never
   has your PC, DHCP or DNS on it, so there is nothing to switch off. The server keeps its fixed address
   `10.37.129.20`.

---

## Step 2. Run setup.sh

`setup.sh` makes sure the server has what the exercises need: the commands the video uses (`sudo`, `tail`, `ls`,
`id`, `cat`, `hostnamectl`, `file`, `less`, `lscpu`), the user `lab` in the groups `adm` and `sudo`, and the log
`/var/log/auth.log` readable by the group `adm`. It fixes only what is missing, and on a server built as in Step 1
it changes nothing. Running it again is safe.

**Path A**, in the Mac's Terminal, in the `linux_shell` folder (it runs the script inside the server, as root):

```bash
prlctl exec ubuntu-server bash -s < setup.sh
```

**Path B**, in the server's window, logged in as `lab`:

```bash
sudo bash /opt/linux_shell/setup.sh
```

**It worked if** the last line is:

```
setup: ubuntu-server is ready: lab is in adm and sudo, adm can read /var/log/auth.log, the video's commands are installed
```

If it printed lines before that one, it fixed something, for example:

```
setup: added lab to the group adm
setup: /var/log/auth.log now belongs to the group adm
setup: the group adm can now read /var/log/auth.log
```

A new group counts from your next login: if you were logged in as `lab`, log out (`exit`) and in again.

---

## Step 3. Check the server with verify.sh

`verify.sh` runs the video's checks: the server is ready, and nothing gets out. It changes nothing.

**Path A**, in the Mac's Terminal, in the `linux_shell` folder:

```bash
prlctl exec ubuntu-server bash -s < verify.sh
```

**Path B**, in the server, as `lab`:

```bash
sudo bash /opt/linux_shell/verify.sh
```

**It worked if** every line says `PASS` and the last line says `all checks passed`:

```
-- the server is ready
PASS  lab is in the groups adm and sudo
PASS  file, less, lscpu and hostnamectl are installed
PASS  lab can read /var/log/auth.log
-- nothing gets out
PASS  no default route (no way off the lab network)
PASS  the hypervisor host 10.37.129.2 does not answer
PASS  the internet (1.1.1.1) is unreachable
all checks passed
```

`10.37.129.2` is where Parallels puts your Mac on the Host-Only network. On VirtualBox's Internal Network that
address belongs to nobody, so the check passes there as well.

---

## Step 4. Start fresh with reset.sh

`sudo` remembers your password for 15 minutes, on the terminal where you typed it. If you typed it in Step 2 or 3,
the first exercise's `sudo cat /etc/shadow` would print the file instead of asking you for the password.
`reset.sh` makes `sudo` forget it, on every terminal.

**Path A**, in the Mac's Terminal, in the `linux_shell` folder:

```bash
prlctl exec ubuntu-server bash -s < reset.sh
```

**Path B**, in the server, as `lab`:

```bash
sudo bash /opt/linux_shell/reset.sh
```

**It worked if** it prints:

```
reset: sudo will ask lab for a password again; for a clean auth.log, go back to the clean-lab snapshot
```

That is all a script inside the server can undo. The rest (the lines each login adds to the logs) goes away only
with the snapshot, next.

---

## Step 5. Take the clean-lab snapshot

As in the hacking lab's [Step 11](../hacking_lab/README.md#step-11-take-the-clean-lab-snapshots), for this one
server, while it runs.

**Already have `clean-lab` from Episode 3,** and `setup.sh` printed only its last line? Then your snapshot is
already right: skip this step. If `setup.sh` fixed something, delete the old snapshot first (Parallels: in the
server's window, **Actions > Manage Snapshots…**; VirtualBox: the **Snapshots** list, **Delete**), then take it
again.

**Path A**, in the Mac's Terminal:

```bash
prlctl snapshot ubuntu-server --name clean-lab
```

**It worked if** it prints `The snapshot with id {…} has been successfully created.`

**Path B:** in the server's window, **Machine > Take Snapshot…**, name it `clean-lab`, click **OK**.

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
**Ctrl + C** stops a command. In `less`, **q** quits. Commands and file names are case-sensitive: `ls` works,
`LS` does not.

---

## Exercises

Each exercise matches a chapter of the video, in the video's order. Do them in this order, starting from a fresh
`clean-lab` (see [Every time you come back to the lab](#every-time-you-come-back-to-the-lab)): exercise 6 looks for
what exercise 1 wrote in the log.

The **Expected** blocks are what the video's server printed. Some parts differ on yours: dates and times, the
numbers in square brackets (process IDs), the machine and boot IDs, sizes, and on VirtualBox, everything that
names the hypervisor or the processor. The pattern is the point: the same kinds of lines in the same places.

### 1. Landed on a server

Try to read the password file as root:

```bash
sudo cat /etc/shadow
```

`sudo` asks for your password. **Type a wrong one on purpose** (make one up, the video typed `nope`; never type a
real password you use anywhere) and press **Enter**. A star appears for each key you type. **Expected:**

```
[sudo: authenticate] Password:
sudo: Authentication failed, try again.
[sudo: authenticate] Password:
```

Give up: press **Ctrl + C**. Now look at the last two lines of the server's authentication log:

```bash
tail -n 2 /var/log/auth.log
```

**Expected** (each line is long; your terminal may wrap it):

```
2026-12-18T14:25:44.297646-05:00 ubuntu-server unix_chkpwd[2027]: password check failed for user (lab)
2026-12-18T14:25:44.298150-05:00 ubuntu-server sudo: pam_unix(sudo:auth): authentication failure; logname= uid=1000 euid=0 tty=/dev/pts/0 ruser=lab rhost=  user=lab
```

Before your third command, the server had written down your failed attempt: who (`user=lab`, `uid=1000`), from
which terminal (`tty=`, yours may differ) and when.

### 2. Where am I?

```bash
pwd
ls
ls -la
```

**Expected:** `pwd` prints `/home/lab`, your home folder. `ls` prints nothing. `ls -la` shows the hidden files
(names that start with a dot):

```
total 24
drwxr-x--- 3 lab  lab  4096 Dec 18 14:15 .
drwxr-xr-x 3 root root 4096 Dec 18 14:12 ..
-rw-r--r-- 1 lab  lab   220 Feb 13  2026 .bash_logout
-rw-r--r-- 1 lab  lab  3771 Feb 13  2026 .bashrc
-rw-r--r-- 1 lab  lab   807 Feb 13  2026 .profile
drwx------ 2 lab  lab  4096 Dec 18 14:25 .ssh
```

On the video's Parallels server, `.ssh` is there. If yours has no `.ssh`, nobody has set up SSH keys for `lab`
yet; that is fine.

Now the map of the whole machine, from the top, `/`:

```bash
cd /
ls
cd
pwd
```

**Expected:** the prompt changes to `lab@ubuntu-server:/$`, then `ls` shows:

```
bin   cdrom  etc   lib         media  opt   root  sbin  srv       sys  usr
boot  dev    home  lost+found  mnt    proc  run   snap  swap.img  tmp  var
```

`cd` on its own takes you home: `pwd` prints `/home/lab` again. The folders that matter in this video: `etc`
(settings), `home` (users), `var` (logs), `tmp` (scratch space) and `proc` (the live machine).

### 3. Who am I?

```bash
id
ls -l /etc/shadow
cat /etc/shadow
```

**Expected:**

```
uid=1000(lab) gid=1000(lab) groups=1000(lab),4(adm),24(cdrom),27(sudo),30(dip),46(plugdev),100(users),101(lxd)
-rw-r----- 1 root shadow 901 Dec 18 14:14 /etc/shadow
cat: /etc/shadow: Permission denied
```

`adm` and `sudo` are the groups that matter here (and `lxd`, which on many servers is a way to become root). The
file's last three permission letters are `---`: everyone who is not root or in the group `shadow` gets nothing,
so you get `Permission denied`.

### 4. What is this machine?

```bash
hostnamectl
```

**Expected:**

```
 Static hostname: ubuntu-server
       Icon name: computer-vm
         Chassis: vm
      Machine ID: 7169d0f170bf4116b930766174862130
         Boot ID: 6181e2cac0b644458594229990fe46fd
    AF_VSOCK CID: 3221225473
  Virtualization: parallels
Operating System: Ubuntu 26.04.1 LTS
          Kernel: Linux 7.0.0-48-generic
    Architecture: arm64
 Hardware Vendor: Parallels International GmbH.
  Hardware Model: Parallels ARM Virtual Machine
    Hardware SKU: Parallels_ARM_VM
Hardware Version: 0.1
Firmware Version: 27.1.0 (58756)
```

(`hostnamectl` also draws a small icon after `vm`.) Your machine ID and boot ID are your own. The kernel's last
numbers change with updates. On VirtualBox, `Virtualization`, `Architecture` and the `Hardware` and `Firmware`
lines describe VirtualBox and your PC instead.

How many processors? A strange file:

```bash
ls -l /proc/cpuinfo
file /proc/cpuinfo
cat /proc/cpuinfo
```

**Expected:** a size of `0`, `file` says `empty`, and yet `cat` prints a page:

```
-r--r--r-- 1 root root 0 Dec 18 14:17 /proc/cpuinfo
/proc/cpuinfo: empty
processor	: 0
BogoMIPS	: 48.00
Features	: fp asimd evtstrm aes pmull sha1 sha2 crc32 atomics fphp asimdhp cpuid asimdrdm jscvt fcma lrcpc dcpop sha3 asimddp sha512 asimdfhm dit uscat ilrcpc flagm sb paca pacg dcpodp flagm2 frint bf16 bti afp
CPU implementer	: 0x41
CPU architecture: 8
CPU variant	: 0x0
CPU part	: 0x000
CPU revision	: 0

processor	: 1
...
```

One block per processor, counted from 0: the video's server has two (`processor : 0` and `processor : 1`). On an
Intel or AMD PC the fields in each block are different; the blocks and their numbering are the pattern.

### 5. Who else is here?

```bash
cat /etc/passwd
ls /home
```

**Expected:** one account per line, fields split by colons. The video's server lists 31; the first, a service
account, and yours:

```
root:x:0:0:root:/root:/bin/bash
daemon:x:1:1:daemon:/usr/sbin:/usr/sbin/nologin
...
www-data:x:33:33:www-data:/var/www:/usr/sbin/nologin
...
lab:x:1000:1000:Lab:/home/lab:/bin/bash
sshd:x:984:65534:sshd user:/run/sshd:/usr/sbin/nologin
```

and `ls /home` prints `lab`. Apart from `root`, only `lab` has a real shell (`/bin/bash`); the services have
`/usr/sbin/nologin`. A few service accounts can differ on your server, and their numbers too.

Then the folder anyone can write to:

```bash
ls -la /tmp
```

**Expected:**

```
total 4
drwxrwxrwt 10 root root  220 Dec 18 17:03 .
drwxr-xr-x 20 root root 4096 Dec 18 14:12 ..
drwxrwxrwt  2 root root   40 Dec 18 14:17 .ICE-unix
drwxrwxrwt  2 root root   40 Dec 18 14:17 .X11-unix
drwxrwxrwt  2 root root   40 Dec 18 14:17 .XIM-unix
drwxrwxrwt  2 root root   40 Dec 18 14:17 .font-unix
-rw-------  1 root root    0 Dec 18 14:18 prl_nettool.lock
drwx------  2 root root   40 Dec 18 14:17 snap-private-tmp
drwx------  3 root root   60 Dec 18 14:17 systemd-private-6181e2cac0b644458594229990fe46fd-ModemManager.service-1erkwr
drwx------  3 root root   60 Dec 18 14:17 systemd-private-6181e2cac0b644458594229990fe46fd-polkit.service-3SUjUW
drwx------  3 root root   60 Dec 18 14:17 systemd-private-6181e2cac0b644458594229990fe46fd-systemd-logind.service-y1Vejf
```

The line ending in a single dot is `/tmp` itself: `drwxrwxrwt`, everyone can write, and the `t` (the sticky bit)
means only a file's owner can delete it. `prl_nettool.lock` is Parallels' own file (not on VirtualBox). The long
`systemd-private-…` names carry the boot ID, so yours differ.

### 6. What has it been doing?

```bash
ls /var/log
less /var/log/auth.log
```

**Expected** from `ls`:

```
README            chrony                 installer                    private
alternatives.log  cloud-init-output.log  journal                      prltools-install.log
apport.log        cloud-init.log         kern.log                     syslog
apt               dist-upgrade           landscape                    sysstat
auth.log          dmesg                  lastlog                      unattended-upgrades
bootstrap.log     dmesg.0                parallels-tools-install.log  wtmp
btmp              dpkg.log               parallels.log
```

(`parallels.log`, `parallels-tools-install.log` and `prltools-install.log` exist only on Parallels.) `less` opens
the log at its first screen. Press **G** (capital, **Shift + G**) to jump to the end, where the newest lines are.
Among the last lines (`less` wraps long lines on screen; here they are unwrapped), your failed `sudo` from exercise 1, and the
logins around it:

```
2026-12-18T14:25:38.761474-05:00 ubuntu-server su[1955]: (to lab) root on pts/0
2026-12-18T14:25:38.761801-05:00 ubuntu-server su[1955]: pam_unix(su-l:session): session opened for user lab(uid=1000) by (uid=0)
2026-12-18T14:25:38.763347-05:00 ubuntu-server systemd-logind[957]: New session 'c4' of user 'lab' with class 'user' and type 'tty'.
2026-12-18T14:25:44.297646-05:00 ubuntu-server unix_chkpwd[2027]: password check failed for user (lab)
2026-12-18T14:25:44.298150-05:00 ubuntu-server sudo: pam_unix(sudo:auth): authentication failure; logname= uid=1000 euid=0 tty=/dev/pts/0 ruser=lab rhost=  user=lab
...
(END)
```

`session opened for user lab` is a login as `lab`. The video logged in with `su` (`su[1955]`), so its lines say
`su`; yours name the way you logged in. `(END)` means
you are at the end of the file. Press **q** to quit.

### 7. One more thing

```bash
ls -l /usr/bin/ls
```

**Expected:**

```
lrwxrwxrwx 1 root root 29 Mar 30  2026 /usr/bin/ls -> ../lib/cargo/bin/coreutils/ls
```

The `l` at the start and the arrow make it a link: Ubuntu 26.04's `ls` is a new version written in Rust. Most of
the core commands are.

Not in the video, but found while building this guide: they do not always behave like the old ones. Ask whether
you can read `auth.log`, first with the shell's own `test`, then with the Rust one in `/usr/bin`:

```bash
test -r /var/log/auth.log; echo $?
/usr/bin/test -r /var/log/auth.log; echo $?
```

**Expected:** `0` (yes), then `1` (no). You can read the file (exercise 6 did), through the group `adm`; on this
server the Rust `test` does not count that group. So is `ls` really `ls`?

---

## Every time you come back to the lab

Go back to the snapshot. It wipes the lines the last session added to the logs, and anything else you changed.

**Path A (Parallels):** in the Mac's Terminal, in the `linux_shell` folder (it uses the hacking lab's `reset.sh`,
which comes in the same ZIP):

```bash
../hacking_lab/reset.sh ubuntu-server
```

**It worked if** it prints `reset: ubuntu-server is back at clean-lab`, in a couple of seconds. The server comes
back running, as it was when you took the snapshot. When you are done: `prlctl stop ubuntu-server`.

**Path B (VirtualBox):** close the server's window and choose **Power off the machine**. Select `ubuntu-server`,
open its **Snapshots** list, select `clean-lab`, click **Restore**, untick **Create a snapshot of the current
machine state**, and click **Restore**. Then **Start** it.

Then log in as `lab` (Step 6) and start with exercise 1.

---

## Troubleshooting

| What you see | What to do |
|---|---|
| `sudo cat /etc/shadow` prints the file without asking for a password | `sudo` remembered your password from earlier (15 minutes, on that terminal). Run `reset.sh` (Step 4), or type `sudo -k`, then try again |
| Logging in takes a minute or two right after the server starts | Normal on the cut-off network: at start, Ubuntu waits up to two minutes for a network that would hand it an address (DHCP), and the lab has none. In the video's lab, the server reported `Startup finished in … 2min 1.629s (userspace)`. Wait, then log in |
| `tail -n 2 /var/log/auth.log` does not show the failed password | Something wrote to the log after it (a new login, for example). Look further back: `tail -n 10 /var/log/auth.log` |
| In exercise 6, the failed `sudo` is not on the last screen of `less` | Other logins came after it. Do exercise 6 right after exercise 1, from a fresh `clean-lab`. Or, in `less`, press **?**, type `password check` and press **Enter** to search backwards |
| `cat: /var/log/auth.log: Permission denied`, or `verify.sh` says `FAIL  lab can read /var/log/auth.log` | Run `setup.sh` (Step 2). If it added `lab` to the group `adm`, log out and in again |
| `FAIL  lab is in the groups adm and sudo` | Run `setup.sh` (Step 2), then log out and in again |
| `setup: missing file less` (or other commands) | Your server lacks them and is cut off. Connect it for a moment: Path A, `prlctl set ubuntu-server --device-set net0 --type shared`; Path B, Adapter 1 to **NAT**. Run the `sudo apt update && sudo apt install -y …` line `setup.sh` printed, then cut the cable again (`--type host-only`; Path B, **Internal Network** `hacklab`) |
| `FAIL  no default route`, `FAIL  the hypervisor host 10.37.129.2 does not answer` or `FAIL  the internet (1.1.1.1) is unreachable` | The server is not cut off. Redo the last item of your path in [Step 1](#step-1-build-the-ubuntu-server). On Path A, check that you ran both `prlsrvctl` lines |
| `prlctl exec` prints `PrlJob_GetResult: Invalid argument. An invalid argument was passed.` | A Parallels hiccup that happens now and then. Run the same command again |
| `prlctl exec` fails with `PRL_ERR_IO_STOPPED` | The server is not running. `prlctl start ubuntu-server`, wait for it to boot, and try again |
| `ls` in your home folder shows `lab-address.sh` | Left over from the hacking lab's B5. `rm lab-address.sh` |
| `reset: ubuntu-server has no snapshot named clean-lab` | Take it first (Step 5). The name must be exactly `clean-lab` |
| A check in your own script says `/var/log/auth.log` is unreadable, though `cat` reads it | `/usr/bin/test` on Ubuntu 26.04 ignores your extra groups (see exercise 7). Use the shell's own `test` (in bash, `test` or `[ … ]` without a path). `verify.sh` does |

For building the server itself (the install, Parallels Tools, the lab address), see the hacking lab's
[Troubleshooting](../hacking_lab/README.md#troubleshooting).

---

## Removing everything

If you use `ubuntu-server` for the hacking lab or other episodes, keep it: this episode only adds the
`clean-lab` snapshot (if you did not have it) and, on Path B, the folder `/opt/linux_shell`. To remove just that
folder, in the server: `sudo rm -r /opt/linux_shell`.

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
| `setup.sh` | Makes sure the server has the video's commands, `lab` in the groups `adm` and `sudo`, and `/var/log/auth.log` readable by `adm`; fixes only what is missing | ubuntu-server, as root |
| `verify.sh` | Checks that the server is ready and that nothing gets out, `PASS` or `FAIL` per check | ubuntu-server, as root |
| `reset.sh` | Makes `sudo` forget `lab`'s remembered password, so exercise 1 asks for it; the rest of a reset is the `clean-lab` snapshot | ubuntu-server, as root |

The server itself is built with the hacking lab's files: `make-iso.sh` and `autoinstall/` (Path A),
`lab-address.sh` (Path B), and its `reset.sh` for the snapshot (Path A). See its
[What each file is](../hacking_lab/README.md#what-each-file-is).
