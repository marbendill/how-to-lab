# One line of Bash that reads 10,000 log lines (Episode 6)

This folder lets you repeat the video **"One line of Bash that reads 10,000 log lines"** on the Marbendill
channel. You log in to an Ubuntu server as an ordinary user, `lab`, and find a web server's access log in your
home folder: 10,116 lines. One line of Bash tells you who made most of them. You build that line one piece at a
time (`cut`, `sort`, `uniq`, `head`, the pipe `|`), then send results to files (`>`, `>>`, `2>`, `tee`), let Bash
rewrite your line (`{20..26}`, `$( )`, `$(( ))`, quotes) and bring old commands back (`Ctrl + R`, `!!`).

The log is in this folder: `access.log`, the same file the video reads. It is a real log of the video's own lab.
Every line is a request that really reached the web server of the hacking lab's `target`: seven visitors clicking
around with `curl`, and one scanner, `gobuster`, guessing folder names. Every address in it is a lab address
(`10.37.129.x`), on a network with no way out.

The server is the `ubuntu-server` from Episode 3's [hacking lab](../hacking_lab/README.md), the same one as in
Episode 4's [Linux shell](../linux_shell/README.md) and Episode 5's [ls and alias](../ls_alias/README.md) labs. You
only need that one machine. If you built any of those labs already, you have it, and this takes about
**10 minutes**. Starting from nothing, plan on **about an hour**, mostly the Ubuntu download and install.

This guide assumes you have never done any of this before. Follow the steps in order. Each step says what you
should see when it worked.

> **Use this lab only on your own computer.** Everything here runs on a server you build yourself, on a network
> with no way out, and the log comes from a web server built to be attacked, in that same lab. Never aim a scanner
> at a machine you do not own, and read only logs you are allowed to read.

---

## Contents

- [What you are building](#what-you-are-building)
- [What you need](#what-you-need)
- [Step 1. Build the Ubuntu server](#step-1-build-the-ubuntu-server)
  - [Path A: Mac with Apple silicon and Parallels Desktop Pro (as in the video)](#path-a-mac-with-apple-silicon-and-parallels-desktop-pro-as-in-the-video)
  - [Path B: Windows PC with VirtualBox](#path-b-windows-pc-with-virtualbox)
- [Step 2. Put the log in the server](#step-2-put-the-log-in-the-server)
- [Step 3. Run setup.sh](#step-3-run-setupsh)
- [Step 4. Check the server with verify.sh](#step-4-check-the-server-with-verifysh)
- [Step 5. Take the clean-lab snapshot](#step-5-take-the-clean-lab-snapshot)
- [Step 6. Put the starting state in place with reset.sh](#step-6-put-the-starting-state-in-place-with-resetsh)
- [Step 7. Log in as lab](#step-7-log-in-as-lab)
- [Exercises](#exercises)
  - [1. 10,116 lines](#1-10116-lines)
  - [2. One line of the log](#2-one-line-of-the-log)
  - [3. Count the addresses](#3-count-the-addresses)
  - [4. Which field number?](#4-which-field-number)
  - [5. Biggest first](#5-biggest-first)
  - [6. Send it to a file](#6-send-it-to-a-file)
  - [7. Errors and tee](#7-errors-and-tee)
  - [8. Bash rewrites your line](#8-bash-rewrites-your-line)
  - [9. What the scanner found](#9-what-the-scanner-found)
  - [10. The habit](#10-the-habit)
- [Make your own log](#make-your-own-log)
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
            ├── /opt/log_pipeline/access.log   the copy you keep (10,116 lines)
            └── /home/lab/access.log           the copy you work on in the exercises
```

A **hypervisor** runs whole extra computers (**virtual machines**, or VMs) on your computer. You build one VM, an
Ubuntu server, on the hypervisor's normal network so it can install its software. Then you **cut the cable**: you
move its network card to a private network with no gateway (nothing forwards anything off it), without your own
computer on it, and with no DHCP or DNS. The server keeps a fixed address, and nothing it does can reach anything
else. `verify.sh` proves that.

Everything in the exercises happens inside the server, in the home folder of the user `lab`. `reset.sh` puts a
fresh copy of the log there and removes the four files the exercises make (`scan.txt`, `counts.txt`, `errors.txt`
and `top.txt`).

**What is in the log.** A web server writes one line per request into its **access log**: who asked, when, for
what, and how the server answered. This one was written by Apache on the hacking lab's `target` (`10.37.129.30`),
which runs a deliberately weak web application, DVWA. Two scripts made the traffic, and both are in this folder so
you can read them: `visitors.sh` (seven visitors, each from its own lab address, `10.37.129.20` to `.26`) and
`scan.sh` (`gobuster` on Kali, `10.37.129.10`). You do not need Kali or the target to do the exercises: the log is
already made. If you have the whole hacking lab and want a log of your own, see
[Make your own log](#make-your-own-log).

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

Nothing else is downloaded: every command in the exercises comes with Ubuntu Server, and the log is in this folder
(1 MB).

> **VMware Workstation Pro** (free) can run the same server: its "LAN Segment" network plays the part of
> VirtualBox's Internal Network. This guide does not walk through it.

---

## Step 1. Build the Ubuntu server

**Already built Episode 3's hacking lab, or the lab of Episode 4 or 5?** Then you have `ubuntu-server`, cut off
and with its `clean-lab` snapshot. Start it (Path A: `prlctl start ubuntu-server`; Path B: select it and click
**Start**), put this folder's files where your path needs them (Path A: download the ZIP of
[A3](../hacking_lab/README.md#a3-put-this-folder-on-your-mac) again if your copy has no `log_pipeline` folder;
Path B: item 6 of [Path B](#path-b-windows-pc-with-virtualbox)), and go to
[Step 2](#step-2-put-the-log-in-the-server).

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
   lab, this one included. A6 and A7 run in its `hacking_lab` folder; from Step 2 on, you work in `log_pipeline`:

   ```bash
   cd ~/Downloads/how-to-lab-main/log_pipeline
   ls
   ```

   **It worked if** you see seven names: `access.log`, `README.md`, `reset.sh`, `scan.sh`, `setup.sh`, `verify.sh` and
   `visitors.sh`.
3. Skip A4 and A5 (Kali and Windows): the exercises do not use them.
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
   checks A9 runs from Kali are done here by `verify.sh` (Step 4), from the server itself.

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
6. **While the server still has the internet**, put the log and this folder's scripts in it, in
   `/opt/log_pipeline` (outside your home folder, so the exercises look the same as in the video):

   ```bash
   sudo mkdir -p /opt/log_pipeline
   cd /opt/log_pipeline
   for f in setup.sh reset.sh verify.sh visitors.sh access.log; do sudo curl -fsSLO "https://raw.githubusercontent.com/marbendill/how-to-lab/main/log_pipeline/$f"; done
   ls
   cd
   ```

   **It worked if** `ls` lists `access.log`, `reset.sh`, `setup.sh`, `verify.sh` and `visitors.sh`. (Already built
   the server and cut the cable? Set the server's **Adapter 1** back to **NAT** for a moment, run these lines, then
   set it back to **Internal Network** `hacklab`.)
7. Cut the cable, [B7](../hacking_lab/README.md#b7-cut-the-cable), for `ubuntu-server` only: **Settings > Network >
   Adapter 1**, **Attached to: Internal Network**, **Name** `hacklab`, **OK**. VirtualBox's Internal Network never
   has your PC, DHCP or DNS on it, so there is nothing to switch off. The server keeps its fixed address
   `10.37.129.20`.

---

## Step 2. Put the log in the server

The log goes to `/opt/log_pipeline/access.log` in the server. That is the copy you keep: `reset.sh` copies it into
`lab`'s home folder every time you start over.

**Path A**, in the Mac's Terminal, in the `log_pipeline` folder. The first line makes the folder in the server and
writes the Mac's `access.log` into it; the second counts its lines there:

```bash
prlctl exec ubuntu-server "mkdir -p /opt/log_pipeline && cat > /opt/log_pipeline/access.log" < access.log
prlctl exec ubuntu-server "wc -l /opt/log_pipeline/access.log"
```

**Path B**, in the server's window, logged in as `lab` (the log came with item 6 of
[Path B](#path-b-windows-pc-with-virtualbox)):

```bash
wc -l /opt/log_pipeline/access.log
```

**It worked if** it prints:

```
10116 /opt/log_pipeline/access.log
```

---

## Step 3. Run setup.sh

`setup.sh` checks that the server has what the exercises need: the user `lab` with a home folder and `bash` as its
shell, the commands the video uses (`cut`, `sort`, `uniq`, `head`, `tail`, `wc`, `grep`, `tee`, `tr`, `cat`,
`date`), and the log in `/opt/log_pipeline`. It changes nothing.

**Path A**, in the Mac's Terminal, in the `log_pipeline` folder (it runs the script inside the server, as root):

```bash
prlctl exec ubuntu-server bash -s < setup.sh
```

**Path B**, in the server's window, logged in as `lab`:

```bash
sudo bash /opt/log_pipeline/setup.sh
```

**It worked if** it prints:

```
setup: ubuntu-server is ready: lab has a home folder and bash, the video's commands are installed, /opt/log_pipeline/access.log has 10116 lines (the video's own log)
```

Any other line starts with `setup:` and says what is missing and how to fix it (see
[Troubleshooting](#troubleshooting)).

---

## Step 4. Check the server with verify.sh

`verify.sh` runs the checks: the server is ready, and nothing gets out. It changes nothing.

**Path A**, in the Mac's Terminal, in the `log_pipeline` folder:

```bash
prlctl exec ubuntu-server bash -s < verify.sh
```

**Path B**, in the server, as `lab`:

```bash
sudo bash /opt/log_pipeline/verify.sh
```

**It worked if** every line says `PASS` and the last line says `all checks passed`:

```
-- the server is ready
PASS  the user lab exists
PASS  the shell of lab is bash
PASS  cut, sort, uniq, tee and tr are installed
PASS  the log is in /opt/log_pipeline
-- nothing gets out
PASS  no default route (no way off the lab network)
PASS  the hypervisor host 10.37.129.2 does not answer
PASS  the internet (1.1.1.1) is unreachable
all checks passed
```

`10.37.129.2` is where Parallels puts your Mac on the Host-Only network. On VirtualBox's Internal Network that
address belongs to nobody, so the check passes there as well.

---

## Step 5. Take the clean-lab snapshot

A **snapshot** is a save point: going back to it takes seconds and wipes whatever you did since. Take it now, as
in the hacking lab's [Step 11](../hacking_lab/README.md#step-11-take-the-clean-lab-snapshots), for this one
server, while it runs.

**Already have `clean-lab` from Episode 3, 4 or 5?** Then skip this step. Your snapshot is older than
`/opt/log_pipeline`, so after going back to it you put the log in again
([Every time you come back to the lab](#every-time-you-come-back-to-the-lab) says how).

**Path A**, in the Mac's Terminal:

```bash
prlctl snapshot ubuntu-server --name clean-lab
```

**It worked if** it prints `The snapshot with id {…} has been successfully created.`

**Path B:** in the server's window, **Machine > Take Snapshot…**, name it `clean-lab`, click **OK**.

---

## Step 6. Put the starting state in place with reset.sh

`reset.sh` puts `lab`'s home folder in the video's starting state: a fresh copy of the log, `access.log`, owned by
`lab`. It first removes the four files the exercises make (`scan.txt`, `counts.txt`, `errors.txt`, `top.txt`), so
you run it again every time you want to start over. It touches nothing else.

**Path A**, in the Mac's Terminal, in the `log_pipeline` folder:

```bash
prlctl exec ubuntu-server bash -s < reset.sh
```

**Path B**, in the server, as `lab`:

```bash
sudo bash /opt/log_pipeline/reset.sh
```

**It worked if** it prints:

```
reset: /home/lab/access.log is in place, 10116 lines (the video's own log); scan.txt, counts.txt, errors.txt and top.txt are gone
```

---

## Step 7. Log in as lab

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
**Ctrl + C** stops a command. The **up arrow** brings back the line you typed before, so you can add to it instead
of typing it again. Commands and file names are case-sensitive: `cut` works, `CUT` does not.

---

## Exercises

Each exercise matches a chapter of the video, in the video's order. Do them in this order, in one go, starting
right after `reset.sh`: exercises 7 and 9 use what the ones before them left behind.

The **Expected** blocks are what the video's server printed, with the log of this folder. With that log your
numbers are the same, down to the last line. Only the date in exercise 6 is your own. (With a log you made
yourself, the numbers differ and the pattern stays: see [Make your own log](#make-your-own-log).)

### 1. 10,116 lines

How big is the log? `wc -l` counts lines. Then the whole answer in one line, the line the rest of the exercises
take apart:

```bash
wc -l access.log
cut -d ' ' -f 1 access.log | sort | uniq -c | sort -rn | head -n 5
```

**Expected:**

```
10116 access.log
```

```
   9230 10.37.129.10
    205 10.37.129.20
    167 10.37.129.21
    140 10.37.129.22
    126 10.37.129.23
```

Ten thousand lines, nobody reads that. But one address made 9,230 of them. The `|` is a **pipe**: it hands the
output of the command on its left to the command on its right. Five small commands, each doing one job.

### 2. One line of the log

Look at one line first. `head -n 1` prints the first line of a file:

```bash
head -n 1 access.log
```

**Expected:**

```
10.37.129.10 - - [20/Dec/2026:19:57:00 -0500] "GET / HTTP/1.1" 200 3398 "-" "gobuster/3.8.2"
```

From left to right: the address that asked, two dashes (two things Apache did not record), the date and time, the
request in quotes (`GET /` asks for the front page), the **status code** (the server's answer: `200` is OK), the
size of the answer in bytes, the page the visitor came from (`"-"`: none), and the **user agent**, the name the
client gives itself.

Every one of those is a **field**, and `cut` picks fields out. `-d ' '` says the fields are split at spaces, and
`-f 1` keeps field 1:

```bash
cut -d ' ' -f 1 access.log | head -n 8
```

**Expected:**

```
10.37.129.10
10.37.129.10
10.37.129.10
10.37.129.10
10.37.129.10
10.37.129.10
10.37.129.22
10.37.129.26
```

`cut` printed 10,116 addresses, and `head -n 8` kept the first eight.

### 3. Count the addresses

`uniq -c` folds lines that repeat into one and counts them. Try it straight away:

```bash
cut -d ' ' -f 1 access.log | uniq -c | head -n 6
```

**Expected:**

```
      6 10.37.129.10
      1 10.37.129.22
      1 10.37.129.26
      1 10.37.129.24
      1 10.37.129.20
      1 10.37.129.25
```

That is not the answer: `10.37.129.10` did not make six requests. `uniq` only compares a line with the one right
above it, so it counts runs, and the same address comes back again further down. The fix is to put the same
addresses next to each other first, and that is what `sort` does:

```bash
cut -d ' ' -f 1 access.log | sort | uniq -c
```

**Expected:**

```
   9230 10.37.129.10
    205 10.37.129.20
    167 10.37.129.21
    140 10.37.129.22
    126 10.37.129.23
    101 10.37.129.24
     83 10.37.129.25
     64 10.37.129.26
```

Every address exactly once, with its real count. Eight visitors: seven made a couple of hundred requests at the
most, and one made 9,230.

### 4. Which field number?

The address is field 1. Which number is the status code? `cut` counts from one, and every space starts a new
field. You could count along the line. Or let the shell count: `tr` swaps one character for another, here every
space for a new line (`'\n'`), and `cat -n` numbers the lines:

```bash
head -n 1 access.log
head -n 1 access.log | tr ' ' '\n' | cat -n
```

**Expected** from the second:

```
     1	10.37.129.10
     2	-
     3	-
     4	[20/Dec/2026:19:57:00
     5	-0500]
     6	"GET
     7	/
     8	HTTP/1.1"
     9	200
    10	3398
    11	"-"
    12	"gobuster/3.8.2"
```

Now you read the number off: the status code is field 9, and the path that was asked for is field 7. The date has
a space in it, so it takes two fields, 4 and 5. The number is only the position after the split: split at another
character, and you count again.

### 5. Biggest first

The same pipeline works on any field. Change the `1` to a `9` and you count status codes:

```bash
cut -d ' ' -f 9 access.log | sort | uniq -c
```

**Expected:**

```
    871 200
      5 301
     17 302
      7 403
   9216 404
```

The biggest count is at the bottom, because `sort` went by the code, not by the count. Add one more `sort` on the
end: `-n` compares as numbers, `-r` reverses, so the biggest comes first.

```bash
cut -d ' ' -f 9 access.log | sort | uniq -c | sort -rn
```

**Expected:**

```
   9216 404
    871 200
     17 302
      7 403
      5 301
```

9,216 lines with a `404`, which means "not found": somebody asked this server for nine thousand pages that do not
exist. Who? Split at the double quotes this time, and keep field 6, the user agent:

```bash
cut -d '"' -f 6 access.log | sort | uniq -c | sort -rn
```

**Expected:**

```
   9230 gobuster/3.8.2
    886 curl/8.18.0
```

`gobuster` is a tool that guesses folder names. A client can lie about its name; this one did not even try.

### 6. Send it to a file

So far everything landed on the screen. `grep` prints only the lines that hold a word, and `-c` counts them
instead. `>` sends a command's output into a file, and `>>` adds to the end of a file:

```bash
grep -c gobuster access.log
grep gobuster access.log > scan.txt
wc -l scan.txt
date >> scan.txt
```

**Expected** (the second and the fourth print nothing, their output went into the file):

```
9230
```

```
9230 scan.txt
```

Now count the lines of `scan.txt` again, without typing the command again. Press **Ctrl + R** and type `wc`. Bash
searches back through what you typed. **Expected:**

```
(reverse-i-search)`wc': wc -l scan.txt
```

Press **Enter** to run it, then look at the last line of the file:

```bash
tail -n 1 scan.txt
```

**Expected** (with your own date and time):

```
9231 scan.txt
```

```
Sun Dec 20 08:25:36 PM EST 2026
```

One line more than before: `>>` added the date at the end. A single `>` would have emptied the file first, so
`date > scan.txt` leaves you one line and no scan.

### 7. Errors and tee

Count two files, one of which does not exist, and send the result to a file:

```bash
wc -l scan.txt access.log.1 > counts.txt
```

**Expected:**

```
wc: access.log.1: No such file or directory
```

The error still landed on the screen. A command has two outputs: the normal one, which `>` caught, and one for
errors, which has the number 2. `2>` sends that one to a file:

```bash
wc -l scan.txt access.log.1 > counts.txt 2> errors.txt
cat counts.txt errors.txt
```

**Expected** (the first prints nothing):

```
  9231 scan.txt
  9231 total
wc: access.log.1: No such file or directory
```

And when you want it on the screen and in a file? `tee` does both, like a T-piece in a pipe: one copy goes into
the file, one goes on.

```bash
cut -d ' ' -f 1 access.log | sort | uniq -c | sort -rn | tee top.txt
head -n 3 top.txt
```

**Expected:**

```
   9230 10.37.129.10
    205 10.37.129.20
    167 10.37.129.21
    140 10.37.129.22
    126 10.37.129.23
    101 10.37.129.24
     83 10.37.129.25
     64 10.37.129.26
```

```
   9230 10.37.129.10
    205 10.37.129.20
    167 10.37.129.21
```

### 8. Bash rewrites your line

Before a command runs, Bash rewrites the line you typed. `echo` just prints what it is given, so it shows you what
Bash made of it:

```bash
echo 10.37.129.{20..26}
echo $(wc -l < access.log)
echo $((9230 * 100 / 10116))
```

**Expected:**

```
10.37.129.20 10.37.129.21 10.37.129.22 10.37.129.23 10.37.129.24 10.37.129.25 10.37.129.26
```

```
10116
```

```
91
```

Braces with two dots make a list: the seven visitors' addresses from one word. `$( )` runs the command inside and
puts its output in its place (`<` feeds the file to `wc`, so it prints the number without the file name).
`$(( ))` does whole-number arithmetic: the scanner made 91 percent of the log.

Quotes decide how much of that Bash does:

```bash
echo "$(grep -c gobuster access.log) of $(wc -l < access.log) lines"
echo '$(grep -c gobuster access.log) of $(wc -l < access.log) lines'
```

**Expected:**

```
9230 of 10116 lines
```

```
$(grep -c gobuster access.log) of $(wc -l < access.log) lines
```

Inside double quotes Bash still runs `$( )`. Inside single quotes it touches nothing.

### 9. What the scanner found

The scanner guessed over nine thousand times. Did any guess hit? Take its lines and pipe them into a second
`grep`, for a `200` with a space on each side (the status code, not a `200` somewhere in a size or a time):

```bash
grep gobuster access.log | grep ' 200 '
```

**Expected:**

```
10.37.129.10 - - [20/Dec/2026:19:57:00 -0500] "GET / HTTP/1.1" 200 3398 "-" "gobuster/3.8.2"
10.37.129.10 - - [20/Dec/2026:19:57:18 -0500] "GET /index.html HTTP/1.1" 200 3417 "-" "gobuster/3.8.2"
10.37.129.10 - - [20/Dec/2026:19:57:42 -0500] "GET /dvwa/.git/HEAD HTTP/1.1" 200 225 "-" "gobuster/3.8.2"
10.37.129.10 - - [20/Dec/2026:19:57:56 -0500] "GET /dvwa/favicon.ico HTTP/1.1" 200 1651 "-" "gobuster/3.8.2"
10.37.129.10 - - [20/Dec/2026:19:58:08 -0500] "GET /dvwa/php.ini HTTP/1.1" 200 357 "-" "gobuster/3.8.2"
10.37.129.10 - - [20/Dec/2026:19:58:13 -0500] "GET /dvwa/robots.txt HTTP/1.1" 200 253 "-" "gobuster/3.8.2"
```

Six hits. Only the path matters, and that is field 7. `!!` stands for the whole line you ran last, so you only
type what comes after it:

```bash
!! | cut -d ' ' -f 7
```

**Expected** (Bash first prints the line it made of `!!`, then runs it):

```
grep gobuster access.log | grep ' 200 ' | cut -d ' ' -f 7
/
/index.html
/dvwa/.git/HEAD
/dvwa/favicon.ico
/dvwa/php.ini
/dvwa/robots.txt
```

Out of 10,116 lines, these six are what the scanner now knows about the server.

### 10. The habit

```bash
cut -d ' ' -f 1 access.log | sort | uniq -c | sort -rn | head -n 1
```

**Expected:**

```
   9230 10.37.129.10
```

The line from exercise 1, and now you can read every piece of it: pick a field, sort, count, sort by the count,
keep the top. When a file is too big to read, do not read it: ask it a question, one small command at a time.

When you are done, your home folder holds the log and the four files you made (`ls -l`):

```
total 1940
-rw-rw---- 1 lab lab 1034139 Dec 21 10:29 access.log
-rw-rw---- 1 lab lab      29 Dec 21 10:29 counts.txt
-rw-rw---- 1 lab lab      44 Dec 21 10:29 errors.txt
-rw-rw---- 1 lab lab  934828 Dec 21 10:29 scan.txt
-rw-rw---- 1 lab lab     168 Dec 21 10:29 top.txt
```

---

## Make your own log

You do not need this for the exercises. It is for when you have the **whole hacking lab** of
[Episode 3](../hacking_lab/README.md) (Kali, `ubuntu-server` and `target`, all three running and cut off) and want
to see where such a log comes from. It takes about five minutes.

> **Lab only.** `gobuster` is a scanner. Here it is aimed at `10.37.129.30`, the target you built to be attacked,
> on a network with no way out. Both scripts refuse any address outside `10.37.129.0/24`.

**1. Empty the target's log**, so only this run's requests are in it.

- **Path A**, Mac's Terminal: `prlctl exec target "truncate -s 0 /var/log/apache2/access.log"`
- **Path B**, in the target's window (user `lab`): `sudo truncate -s 0 /var/log/apache2/access.log`

Both print nothing.

**2. Start the visitors and the scan, one right after the other.** The visitors run on the server and take a bit
over a minute; the scan runs in Kali and takes about two.

- The visitors. **Path A**, Mac's Terminal, in the `log_pipeline` folder:
  `prlctl exec ubuntu-server bash -s < visitors.sh`. **Path B**, in the server, as `lab`:
  `sudo bash /opt/log_pipeline/visitors.sh`
- The scan, typed in **Kali's window** (open a terminal there). It is the line `scan.sh` runs:

  ```bash
  for path in / /dvwa/; do gobuster dir --quiet --no-error --no-progress --threads 4 --delay 30ms --url "http://10.37.129.30$path" --wordlist /usr/share/wordlists/dirb/common.txt; done
  ```

**It worked if** the visitors end with `visitors: done`, and Kali lists what `gobuster` found, 19 lines that start
and end like this:

```
.hta                 (Status: 403) [Size: 317]
.htaccess            (Status: 403) [Size: 317]
.htpasswd            (Status: 403) [Size: 317]
index.html           (Status: 200) [Size: 10672]
```

```
php.ini              (Status: 200) [Size: 154]
phpinfo.php          (Status: 302) [Size: 0] [--> login.php]
robots.txt           (Status: 200) [Size: 25]
tests                (Status: 301) [Size: 357] [--> http://10.37.129.30/dvwa/tests/]
```

That is the scanner's side of the story. The log is the server's side of the same two minutes.

**3. Copy the target's log to the server**, over the log you keep in `/opt/log_pipeline`.

- **Path A**, Mac's Terminal (one line: the first half reads the log in the target, the second writes it in the
  server):

  ```bash
  prlctl exec target "cat /var/log/apache2/access.log" | prlctl exec ubuntu-server "cat > /opt/log_pipeline/access.log"
  ```

- **Path B**: the server fetches it from the target's own web server. In the target's window:
  `sudo install -m 644 /var/log/apache2/access.log /var/www/html/access.log`. Then in the server:
  `sudo curl -s -o /opt/log_pipeline/access.log http://10.37.129.30/access.log`. Then in the target again:
  `sudo rm /var/www/html/access.log`

**4. Run `reset.sh`** as in [Step 6](#step-6-put-the-starting-state-in-place-with-resetsh). **It worked if** it now
says `a log of your own`. The run made for this guide printed:

```
reset: /home/lab/access.log is in place, 10119 lines (a log of your own); scan.txt, counts.txt, errors.txt and top.txt are gone
```

Log in as `lab` and do the exercises again. What differs from the video's log:

- **The dates and times** are your own run's, from the target's clock.
- **The number of lines.** The run above gave 10,119, not 10,116. The eight addresses had the video's counts, with
  one more for `10.37.129.20` (the `curl` of Path B's copy), and two extra lines came from the address `::1`:

  ```
  ::1 - - [21/Dec/2026:11:07:08 -0500] "OPTIONS * HTTP/1.0" 200 126 "-" "Apache/2.4.66 (Ubuntu) (internal dummy connection)"
  ```

  That is Apache talking to itself while it puts idle workers away. The longer you wait before you copy the log,
  the more of these you get. Exercise 3 then shows nine addresses, and you already know how to find out who `::1`
  is: field 6, split at the double quotes.
- **The order of the first lines**: who gets in between the scanner's requests is a matter of milliseconds.
- **The scanner's numbers**, if your Kali has another version of `gobuster` or of the word list
  (`common.txt` had 4,614 words here, asked for twice).

For the video's numbers again, put this folder's `access.log` back ([Step 2](#step-2-put-the-log-in-the-server))
and run `reset.sh`.

---

## Every time you come back to the lab

Start the server if it is off (Path A: `prlctl start ubuntu-server`; Path B: select it and click **Start**), run
`reset.sh` as in [Step 6](#step-6-put-the-starting-state-in-place-with-resetsh), then log in as `lab`
([Step 7](#step-7-log-in-as-lab)) and start with exercise 1. `reset.sh` removes `scan.txt`, `counts.txt`,
`errors.txt` and `top.txt` and puts a fresh copy of the log in your home folder.

To wipe everything else you did on the server as well, go back to the `clean-lab` snapshot first. If you took that
snapshot before this episode (in Episode 3, 4 or 5), it has no `/opt/log_pipeline`: put the log in again
([Step 2](#step-2-put-the-log-in-the-server)), then run `reset.sh`.

**Path A (Parallels):** in the Mac's Terminal, in the `log_pipeline` folder (it uses the hacking lab's `reset.sh`,
which comes in the same ZIP):

```bash
../hacking_lab/reset.sh ubuntu-server
prlctl exec ubuntu-server "mkdir -p /opt/log_pipeline && cat > /opt/log_pipeline/access.log" < access.log
prlctl exec ubuntu-server bash -s < reset.sh
```

**Path B (VirtualBox):** close the server's window and choose **Power off the machine**. Select `ubuntu-server`,
open its **Snapshots** list, select `clean-lab`, click **Restore**, untick **Create a snapshot of the current
machine state**, and click **Restore**. Then **Start** it, log in, and run `sudo bash /opt/log_pipeline/reset.sh`.
(If you put the files in `/opt/log_pipeline` after you took `clean-lab`, the snapshot does not have them: fetch
them again as in item 6 of [Path B](#path-b-windows-pc-with-virtualbox).)

When you are done: Path A, `prlctl stop ubuntu-server`; Path B, close the window and choose **Power off the
machine**.

---

## Troubleshooting

| What you see | What to do |
|---|---|
| `setup: there is no /opt/log_pipeline/access.log yet` or `reset: there is no /opt/log_pipeline/access.log` | The log is not in the server, or you went back to a snapshot from before it was. Do [Step 2](#step-2-put-the-log-in-the-server) |
| `wc -l access.log` says `wc: access.log: No such file or directory` | `reset.sh` has not run, or you are not in your home folder. Type `cd`, and if the file is still missing run `reset.sh` ([Step 6](#step-6-put-the-starting-state-in-place-with-resetsh)) |
| `cut: access.log: Permission denied` | You are not `lab`: `reset.sh` gives the copy to `lab` only. Log in as `lab` ([Step 7](#step-7-log-in-as-lab)) |
| Your counts are not the ones in this guide | `setup.sh` and `reset.sh` say which log you have: `the video's own log` or `a log of your own`. For the video's numbers, put this folder's `access.log` in again ([Step 2](#step-2-put-the-log-in-the-server)) and run `reset.sh` |
| `cut` prints whole lines, or nothing changes when you change the field number | The split character is wrong. There is one space between the quotes in `-d ' '` |
| In exercise 4, everything stays on one line | Type `'\n'` with single quotes and a backslash (`\`), not a slash (`/`) |
| In exercise 6, **Ctrl + R** and `wc` shows another command | It shows the newest line with `wc` in it. Press **Ctrl + R** again to go further back, or **Ctrl + C** to leave the search and type the command |
| In exercise 9, `!!` runs something else | `!!` is the line you ran last. If you ran anything after the first `grep` line, run that line again, then the `!!` line |
| `scan.txt` has 9,232 lines or more | You ran `date >> scan.txt` more than once. `>>` adds every time. Run `grep gobuster access.log > scan.txt` again: `>` starts the file over |
| Logging in takes a minute or two right after the server starts | Normal on the cut-off network: at start, Ubuntu waits up to two minutes for a network that would hand it an address (DHCP), and the lab has none. Wait, then log in |
| `setup: missing …` and a list of commands | Your server lacks them and is cut off. Connect it for a moment: Path A, `prlctl set ubuntu-server --device-set net0 --type shared`; Path B, Adapter 1 to **NAT**. Run the line `setup.sh` printed, then cut the cable again (`--type host-only`; Path B, **Internal Network** `hacklab`) |
| `FAIL  no default route`, `FAIL  the hypervisor host 10.37.129.2 does not answer` or `FAIL  the internet (1.1.1.1) is unreachable` | The server is not cut off. Redo the last item of your path in [Step 1](#step-1-build-the-ubuntu-server). On Path A, check that you ran both `prlsrvctl` lines |
| `prlctl exec` prints `PrlJob_GetResult: Invalid argument. An invalid argument was passed.` | A Parallels hiccup that happens now and then. Run the same command again |
| `prlctl exec` fails with `PRL_ERR_IO_STOPPED` | The server is not running. `prlctl start ubuntu-server`, wait for it to boot, and try again |
| `reset: ubuntu-server has no snapshot named clean-lab` | Take it first ([Step 5](#step-5-take-the-clean-lab-snapshot)). The name must be exactly `clean-lab` |

For building the server itself (the install, Parallels Tools, the lab address), see the hacking lab's
[Troubleshooting](../hacking_lab/README.md#troubleshooting).

---

## Removing everything

If you use `ubuntu-server` for the hacking lab or other episodes, keep it. To take this episode out of it, remove
the log and the files you made. In the server, as `lab`:

```bash
rm -f access.log scan.txt counts.txt errors.txt top.txt
sudo rm -r /opt/log_pipeline
```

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
| `access.log` | The video's log: 10,116 real requests to the lab's own web server, made by `visitors.sh` and `scan.sh` on 20 December 2026 | read in ubuntu-server, as lab |
| `setup.sh` | Checks that the server has the user `lab` with `bash`, the video's commands and the log in `/opt/log_pipeline`, and says which log it is; changes nothing | ubuntu-server, as root |
| `verify.sh` | Checks that the server is ready and that nothing gets out, `PASS` or `FAIL` per check | ubuntu-server, as root |
| `reset.sh` | Puts a fresh copy of the log in `lab`'s home folder and removes the four files the exercises make | ubuntu-server, as root |
| `visitors.sh` | The ordinary traffic of the log: seven visitors with `curl`, each from its own lab address, log in to DVWA on the target and click around. Only for [Make your own log](#make-your-own-log) | ubuntu-server, as root |
| `scan.sh` | The noisy address of the log: `gobuster` asks the target for every word of Kali's list, under `/` and under `/dvwa/`. Only for [Make your own log](#make-your-own-log) | Kali |

The server itself is built with the hacking lab's files: `make-iso.sh` and `autoinstall/` (Path A),
`lab-address.sh` (Path B), and its `reset.sh` for the snapshot (Path A). See its
[What each file is](../hacking_lab/README.md#what-each-file-is).
