# Hacking lab (Episode 3)

This folder rebuilds the lab from the video **"Build a free hacking lab that can't touch your home network"** on
the Marbendill channel. You get the same four virtual machines: Kali Linux (the attacker), Windows 11, an Ubuntu
server, and a deliberately weak target. They sit on a private network that has no way out to your home network
or the internet, and you can put any of them back to a clean state in seconds. Then you can repeat every step of
the video yourself, and use the lab for the episodes that follow.

This guide assumes you have never done any of this before. Follow the steps in order and don't skip any. Each
step says what you should see when it worked. Plan on **3 to 5 hours** the first time, mostly waiting for
downloads and installs (Windows 11 takes the longest).

> **Use this lab only on your own computer.** The target is weak on purpose: it has an open FTP server, a guest
> share, a password of `password`, and a web application built to be hacked. Keep it on the cut-off lab network
> this guide builds, and never point these tools at systems you do not own or have permission to test.

---

## Contents

- [What you are building](#what-you-are-building)
- [What you need](#what-you-need)
- [Step 0. Pick your path](#step-0-pick-your-path)
- [Path A: Mac with Apple silicon and Parallels Desktop Pro (as in the video)](#path-a-mac-with-apple-silicon-and-parallels-desktop-pro-as-in-the-video)
  - [A1. Install Parallels Desktop Pro](#a1-install-parallels-desktop-pro)
  - [A2. Install xorriso](#a2-install-xorriso)
  - [A3. Put this folder on your Mac](#a3-put-this-folder-on-your-mac)
  - [A4. Make the Kali Linux VM](#a4-make-the-kali-linux-vm)
  - [A5. Make the Windows 11 VM](#a5-make-the-windows-11-vm)
  - [A6. Make the Ubuntu install disc](#a6-make-the-ubuntu-install-disc)
  - [A7. Create the Ubuntu server](#a7-create-the-ubuntu-server)
  - [A8. Make the target](#a8-make-the-target)
  - [A9. Cut the cable](#a9-cut-the-cable)
- [Path B: Windows PC with VirtualBox](#path-b-windows-pc-with-virtualbox)
  - [B1. Install VirtualBox and 7-Zip](#b1-install-virtualbox-and-7-zip)
  - [B2. Download the three systems](#b2-download-the-three-systems)
  - [B3. Add the Kali Linux VM](#b3-add-the-kali-linux-vm)
  - [B4. Make the Windows 11 VM](#b4-make-the-windows-11-vm)
  - [B5. Create the Ubuntu server](#b5-create-the-ubuntu-server)
  - [B6. Make the target](#b6-make-the-target)
  - [B7. Cut the cable](#b7-cut-the-cable)
- [Step 10. Check the lab with verify.sh](#step-10-check-the-lab-with-verifysh)
- [Step 11. Take the clean-lab snapshots](#step-11-take-the-clean-lab-snapshots)
- [Exercises](#exercises)
- [Every time you come back to the lab](#every-time-you-come-back-to-the-lab)
- [Troubleshooting](#troubleshooting)
- [Removing everything](#removing-everything)
- [What each file is](#what-each-file-is)

---

## What you are building

```
Your computer
└── Hypervisor (Parallels Desktop Pro on a Mac, or VirtualBox on a Windows PC)
    └── lab network 10.37.129.0/24
        (Parallels: "Host-Only" with the Mac cut off and DHCP off; VirtualBox: an "Internal Network")
        ├── kali            10.37.129.10   the attacker: you type the attacks here
        ├── windows         10.37.129.11   Windows 11, a normal desktop to practise on later
        ├── ubuntu-server   10.37.129.20   a plain Ubuntu Server, the base the target is cloned from
        └── target          10.37.129.30   weak on purpose: FTP, SSH, SMB and DVWA (a web app built to be hacked)
```

A **hypervisor** is a program that runs whole extra computers (**virtual machines**, or VMs) in windows on your
computer. Each VM has a virtual network card. You first build every VM on the hypervisor's normal network, which
reaches the internet, so it can install its software. Then you **cut the cable**: you move all four network cards
to a private network that has

- **no gateway**: no machine that forwards anything off the lab network, so the internet and your home network
  are out of reach;
- **no host**: your own computer is not on it (in Parallels you switch that off; VirtualBox's Internal Network
  never has it);
- **no DHCP and no DNS**: nothing hands out addresses or looks up internet names. In the video, Parallels' DNS
  server kept answering internet names after the cut, and turning DHCP off is what stopped it.

So every machine gets a **fixed address** (the numbers above), and Kali gets the names of the others in its
`/etc/hosts` file. `verify.sh` then proves both halves: the lab machines reach each other, and nothing gets out.

Last, you take a **snapshot** of each VM, called `clean-lab`: a save point. Whatever you break later, going back
to it takes seconds.

---

## What you need

**Hardware**

| | Minimum | Recommended |
|---|---|---|
| Your computer's memory (RAM) | 16 GB | 32 GB |
| Memory you give the VMs | Kali 4 GB, Windows 4 GB, ubuntu-server 2 GB, target 2 GB | the video: ubuntu-server and target 4 GB each |
| Processor | Path A: a Mac with Apple silicon (M1 or newer). Path B: a 64-bit Intel or AMD PC (x86-64) | |
| Free disk space | 120 GB | 200 GB |
| Internet | needed until you cut the cable (A9 or B7) | |

**Software**

| What | Where it comes from | Cost |
|---|---|---|
| Path A: **Parallels Desktop Pro** (or Business) 27 | parallels.com | Paid, with a free trial. The **Standard** edition does not include the `prlctl` and `prlsrvctl` commands this path uses |
| Path A: Homebrew and `xorriso` | brew.sh | free |
| Path B: **VirtualBox** 7.2 | virtualbox.org | free (GPLv3). You do **not** need the Extension Pack |
| Path B: 7-Zip | 7-zip.org | free |
| **Ubuntu Server 26.04.1 LTS** (arm64 for Path A, amd64 for Path B) | ubuntu.com | free |
| **Kali Linux 2026.3** (Path A: the arm64 installer; Path B: the VirtualBox image) | kali.org | free |
| **Windows 11** | microsoft.com (Path A: Parallels downloads it for you) | Free to install and use for a lab. Until you activate it, Windows shows a watermark and some settings are locked. Microsoft also offers a 90-day evaluation |
| Ubuntu packages (vsftpd, Samba, Apache, PHP, MariaDB, git) | Ubuntu's own archive, installed by `make-vulnerable.sh` | free |
| DVWA, pinned to commit `5c41a21910ff71d9aabfa356193c2fb9af035661` | github.com/digininja/DVWA, fetched by `make-vulnerable.sh` | free |

> **VMware Workstation Pro** (free) can build the same lab: its "LAN Segment" network plays the part of
> VirtualBox's Internal Network. This guide does not walk through it.

---

## Step 0. Pick your path

**On a Mac:** click the Apple menu () > **About This Mac**. **Chip: Apple M1, M2, M3, M4…** means Apple silicon:
take **Path A**. An Intel Mac can take Path B instead (install VirtualBox for macOS / Intel hosts).

**On Windows 10 or 11:** press the **Windows key**, type `About your PC`, press **Enter**, and read **System type**.
**x64-based processor** means **Path B**. An **ARM-based processor** cannot run this lab with VirtualBox.

Path A is exactly what the video does, command for command. Path B builds the same lab with the same addresses,
names and scripts, in VirtualBox. **Path B has not been tested on a Windows PC by the channel yet** (the video was
filmed on a Mac). If a step does not match what you see, open an issue on the repository.

> **Windows PCs: make sure virtualization is switched on.** Press **Ctrl + Shift + Esc** to open Task Manager,
> click **Performance**, then **CPU**, and look for **Virtualization: Enabled**. If it says **Disabled**, restart
> the PC into its BIOS/UEFI setup (usually **F2**, **F10**, **Del** or **Esc** while it starts), set **Intel VT-x**,
> **Intel Virtualization Technology**, **AMD-V** or **SVM Mode** to **Enabled**, then save and exit.

---

## Path A: Mac with Apple silicon and Parallels Desktop Pro (as in the video)

The commands in this path go into the Mac's **Terminal** app (press **Cmd + Space**, type `Terminal`, press
**Enter**), unless the step says Kali or Windows. Type each command and press **Enter**.

### A1. Install Parallels Desktop Pro

1. Go to https://www.parallels.com/products/desktop/ and download Parallels Desktop. Choose the **Pro Edition**
   when you buy it or start the trial.
2. Open the downloaded `.dmg` file, double-click **Install**, and follow the prompts.
3. Sign in or create a Parallels account when it asks, and start the trial or enter your key.

Check that the command-line tools are there, in Terminal:

```bash
prlctl --version
```

**It worked if** you see a line like `prlctl version 27.1.0 (58756)` (the video used this version). If it says
`command not found`, you have the Standard edition: upgrade to Pro, or take Path B with VirtualBox.

### A2. Install xorriso

`make-iso.sh` (Step A6) uses `xorriso` to make a copy of the Ubuntu installer that installs by itself. It comes
from Homebrew.

1. If you do not have Homebrew yet, go to https://brew.sh, copy the install command shown there into Terminal,
   and follow what it prints.
2. Then:

```bash
brew install xorriso
xorriso -version | head -1
```

**It worked if** the last line starts with `GNU xorriso 1.5`.

### A3. Put this folder on your Mac

1. Open https://github.com/marbendill/how-to-lab, click the green **Code** button, then **Download ZIP**.
2. Open the ZIP in your **Downloads** folder. macOS unpacks it into `how-to-lab-main`.
3. In Terminal:

```bash
cd ~/Downloads/how-to-lab-main/hacking_lab
chmod +x *.sh
ls
```

**It worked if** you see `README.md  autoinstall  lab-address.sh  make-iso.sh  make-vulnerable.sh  reset.sh  setup.sh  verify.sh`.
Every later Mac command in this guide runs in this folder: if you open a new Terminal window, run the `cd` line again.

### A4. Make the Kali Linux VM

Kali is the attacker. On Apple silicon you install it from Kali's ARM installer (there is no ready-made Parallels
image).

1. Go to https://www.kali.org/get-kali/, choose **Installer Images**, then **Apple Silicon (ARM64)**, and download
   the **Installer** for Kali 2026.3.
2. In Parallels, **File > New…**, choose **Install Windows, Linux or macOS from an image file**, click
   **Continue**, and select the Kali `.iso`. If Parallels cannot tell which system it is, choose **Ubuntu**:
   Kali's own Parallels instructions do the same.
3. **Name:** type exactly `Kali Linux` (the commands and `reset.sh` use this name). Tick **Customize settings
   before installation**, then click **Create**.
4. In **Hardware**: **CPU & Memory** at least **2** processors and **4096 MB**. **Network > Source: Shared
   Network**. Never **Bridged** for a lab. Close the window and click **Continue**.
5. In the Kali installer choose **Graphical install** and accept the defaults. Keep the host name `kali`. Pick a
   user name and password you will remember. Keep the default desktop and tools.
6. When it restarts, log in. Kali's Parallels Tools install fails on recent Kali; the lab does not need them, you
   type in Kali's own window.
7. In Kali, open **Terminal Emulator** from the top bar and fetch this folder (Kali still has the internet now):

```bash
git clone https://github.com/marbendill/how-to-lab.git
cd how-to-lab/hacking_lab
ls
```

**It worked if** `ls` shows the same list as in A3.

### A5. Make the Windows 11 VM

1. In Parallels, **File > New…**, choose **Get Windows 11 from Microsoft**, and follow the prompts. Parallels
   downloads and installs Windows by itself; this takes a while.
2. Keep the VM's name `Windows 11`. Its network is **Shared Network** by default: leave it.
3. Finish the Windows setup and log in.

### A6. Make the Ubuntu install disc

The video's Ubuntu server installs with no questions at all, because its installer disc carries an answer file,
`autoinstall/autoinstall.yaml.in`. It creates the user `lab`, installs SSH, sets the lab address
`10.37.129.20`, powers off when done, and on its first start installs Parallels Tools from a second disc.

1. Go to https://cdimage.ubuntu.com/releases/26.04/release/ and download
   `ubuntu-26.04.1-live-server-arm64.iso` (about 3 GB) into **Downloads**.
2. In Terminal, in this folder, make the disc. Put your own password for the user `lab` between the quotes:

```bash
mkdir -p /Users/Shared/lab
LAB_PASSWORD='choose-one' ./make-iso.sh ~/Downloads/ubuntu-26.04.1-live-server-arm64.iso /Users/Shared/lab/ubuntu.iso
cp "/Applications/Parallels Desktop.app/Contents/Resources/Tools/prl-tools-lin-arm.iso" /Users/Shared/lab/tools.iso
```

**It worked if** `make-iso.sh` ends with a line that starts `make-iso: wrote` and names the new disc (before that,
xorriso prints a few screens of progress). `/Users/Shared/lab` is the folder the video used: Parallels can read it, and
it is not inside your home folder.

### A7. Create the Ubuntu server

This is the chapter **"Create an Ubuntu server"**. Use `--memsize 2048` instead of `4096` if your Mac has 16 GB.

```bash
prlctl create ubuntu-server --distribution ubuntu
prlctl set ubuntu-server --cpus 2 --memsize 4096
prlctl set ubuntu-server --device-set net0 --type shared
```

**It worked if** you see `The VM has been successfully created.`, then `The VM has been successfully configured.`
twice. The last command also prints a line like `Configured net0 (+) type=shared mac=001C425E5383 card=virtio`
(your MAC address differs).

Put the two discs in and start it:

```bash
prlctl set ubuntu-server --device-set cdrom0 --image /Users/Shared/lab/ubuntu.iso --connect
prlctl set ubuntu-server --device-add cdrom --image /Users/Shared/lab/tools.iso --connect
prlctl start ubuntu-server
prlctl list ubuntu-server
```

**It worked if** you see `The VM has been successfully started.` and `prlctl list` shows `running` next to
`ubuntu-server`. The install now runs by itself. Wait until it switches the VM off: in the video's lab that took
about five minutes. Run `prlctl list ubuntu-server` now and then until it says `stopped`. Then take the installer disc
out and start the installed system:

```bash
prlctl set ubuntu-server --device-set cdrom0 --disconnect
prlctl start ubuntu-server
```

On this first start it installs Parallels Tools, which lets the Mac run commands in it. Give it a few minutes,
then:

```bash
prlctl exec ubuntu-server hostnamectl hostname
prlctl exec ubuntu-server ip -br -4 addr
```

**It worked if** the first prints `ubuntu-server`, and the second shows `10.37.129.20/24` on `enp0s5`, next to a
second address from Parallels' Shared network. The video showed:

```
lo               UNKNOWN        127.0.0.1/8
enp0s5           UP             10.37.129.20/24 10.211.55.26/24 metric 1024
```

### A8. Make the target

This is the chapter **"Make a target"**: the target is a clone of the server, made weak by one script,
`make-vulnerable.sh`. Read its first lines (`head -9 make-vulnerable.sh`): they list every weakness.

```bash
prlctl stop ubuntu-server
prlctl clone ubuntu-server --name target
prlctl start target
```

**It worked if** you see `The VM has been successfully stopped.`, `The VM has been successfully cloned.` and
`The VM has been successfully started.`. Wait a minute for the target to boot, then run the script in it (it
needs the internet, which the target still has, and takes a few minutes):

```bash
prlctl exec target bash -s < make-vulnerable.sh
```

**It worked if** you see the seven steps and the five open ports, as in the video:

```
[1/7] new identity: hostname target, address 10.37.129.30, new machine id, new SSH host keys
[2/7] installing packages (vsftpd, samba, apache, php, mariadb)
[3/7] FTP: anonymous login on
[4/7] SSH: user admin with password "password"
[5/7] SMB: share "public", guests can read and write
[6/7] WEB: DVWA, security level low
[7/7] done. Listening now:
        *:80
        0.0.0.0:139
        0.0.0.0:21
        0.0.0.0:22
        0.0.0.0:445
        [::]:139
        [::]:22
        [::]:445
```

If it stops with a line that starts with `failed:`, the full log is `/var/log/make-vulnerable.log` in the target.
Running the script again is safe.

### A9. Cut the cable

This is the chapter **"Cut the cable"**. Start the server again and move all four network cards to Parallels'
**Host-Only** network:

```bash
prlctl start ubuntu-server
prlctl set "Kali Linux" --device-set net0 --type host-only
prlctl set "Windows 11" --device-set net0 --type host-only
prlctl set ubuntu-server --device-set net0 --type host-only
prlctl set target --device-set net0 --type host-only
```

**It worked if** each `prlctl set` prints `Configured net0 (+) type=host …` and `The VM has been successfully
configured.`

Host-Only still has two ways out, and the video closes both. In **Kali's** terminal, the first one:

```bash
ping -c 2 -q 10.37.129.2
```

**Expected:** `2 packets transmitted, 2 received`. That is your Mac answering. Cut the Mac off the network, in
the **Mac's** Terminal:

```bash
prlsrvctl net set Host-Only --connect-host-to-net off
```

Run the same `ping` in Kali again. **Expected:** `2 packets transmitted, 0 received, 100% packet loss`.

The second way out is Parallels' DNS server at `10.37.129.1`. In Kali:

```bash
dig +noall +comments @10.37.129.1 example.com
```

**Expected:** `status: NOERROR`. It still looks up internet names for the lab: a leak. Turn off Host-Only's DHCP,
which runs that DNS server too, in the **Mac's** Terminal:

```bash
prlsrvctl net set Host-Only --dhcp-server off --dhcp6-server off
```

In Kali, ask again:

```bash
dig +time=2 +tries=1 +noall +comments @10.37.129.1 example.com
```

**Expected:** `;; communications error to 10.37.129.1#53: timed out`, then `;; no servers could be reached`.

> These two `prlsrvctl` settings change the whole Host-Only network: every VM you have on Host-Only loses the
> Mac, DHCP and DNS. To undo them, see [Removing everything](#removing-everything).

With DHCP off, every machine needs a fixed address. The Ubuntu server and the target already have theirs. **Kali**,
in its terminal, in the `hacking_lab` folder:

```bash
sudo ./setup.sh
```

**It worked if** it prints `setup: kali is 10.37.129.10/24 on eth0, no gateway, IPv6 off; /etc/hosts has windows, ubuntu-server, target`.
It does what the video typed by hand with `nmcli` and `printf … >> /etc/hosts`. Running it again changes nothing.

**Windows**, from the Mac's Terminal (as in the video):

```bash
prlctl exec "Windows 11" netsh int ip set address Ethernet static 10.37.129.11 255.255.255.0
prlctl exec "Windows 11" netsh int ip show addresses Ethernet
```

**It worked if** the second command shows:

```
Configuration for interface "Ethernet"
    DHCP enabled:                         No
    IP Address:                           10.37.129.11
    Subnet Prefix:                        10.37.129.0/24 (mask 255.255.255.0)
```

Now go to [Step 10](#step-10-check-the-lab-with-verifysh).

---

## Path B: Windows PC with VirtualBox

Same lab, same addresses, same scripts. The differences: VirtualBox has ready-made Kali, you install Ubuntu
Server with its normal installer (`make-iso.sh` needs Mac or Linux tools), and the cut-off network is
VirtualBox's **Internal Network**, which never has your PC, DHCP or DNS on it. So there is nothing to switch off,
and `verify.sh` still proves it.

### B1. Install VirtualBox and 7-Zip

1. Go to https://www.virtualbox.org/wiki/Downloads and click **Windows hosts** (VirtualBox 7.2).
2. Run the installer and accept the defaults. If it says it needs the **Microsoft Visual C++ Redistributable**,
   install the x64 version from https://learn.microsoft.com/cpp/windows/latest-supported-vc-redist and run the
   VirtualBox installer again. When Windows warns that the network will briefly disconnect, click **Yes**.
3. Go to https://www.7-zip.org and install the 64-bit Windows version. Kali's VirtualBox image is a `.7z` file.

### B2. Download the three systems

| System | Where | File |
|---|---|---|
| Kali Linux 2026.3 | https://www.kali.org/get-kali/ > **Virtual Machines** > **VirtualBox** | `kali-linux-2026.3-virtualbox-amd64.7z` (about 3.6 GB) |
| Ubuntu Server 26.04.1 | https://releases.ubuntu.com/26.04/ > **Server install image** | `ubuntu-26.04.1-live-server-amd64.iso` |
| Windows 11 | https://www.microsoft.com/software-download/windows11 > **Download Windows 11 Disk Image (ISO) for x64 devices** | an `.iso` of several GB |

### B3. Add the Kali Linux VM

1. In **Downloads**, right-click the Kali `.7z` file, choose **7-Zip > Extract Here**, and wait. You get a folder
   with a `.vbox` file in it.
2. In VirtualBox, **Machine > Add…**, open that folder and select the `.vbox` file.
3. Right-click the new VM, **Settings**: **General > Name:** type `Kali Linux`. **Network > Adapter 1 > Attached
   to: NAT** (the default). Never **Bridged Adapter** for a lab. Click **OK**.
4. **Start** it and log in with user `kali`, password `kali`.
5. Open **Terminal Emulator** from the top bar and fetch this folder:

```bash
git clone https://github.com/marbendill/how-to-lab.git
cd how-to-lab/hacking_lab
ls
```

**It worked if** you see `README.md  autoinstall  lab-address.sh  make-iso.sh  make-vulnerable.sh  reset.sh  setup.sh  verify.sh`.

### B4. Make the Windows 11 VM

1. In VirtualBox, **Machine > New…**. **Name:** `Windows 11`. **ISO Image:** the Windows `.iso`. Leave **Install
   OS Using Unattended Installation** unticked.
2. **Base Memory:** **4096 MB**. **Processors:** **2**. **Hard disk:** **64 GB**. VirtualBox adds the TPM and Secure
   Boot that Windows 11 needs by itself when the type is Windows 11.
3. **Finish**, then **Start**. Follow the Windows installer. When it asks for a product key, choose **I don't have a
   product key**. Finish the setup and log in. Adapter 1 is on **NAT**: leave it.

### B5. Create the Ubuntu server

This is the chapter **"Create an Ubuntu server"**, by hand.

1. **Machine > New…**. **Name:** `ubuntu-server`. **ISO Image:** `ubuntu-26.04.1-live-server-amd64.iso`. Leave
   **Install OS Using Unattended Installation** unticked.
2. **Base Memory:** **4096 MB** (2048 is enough on a 16 GB PC). **Processors:** **2**. **Hard disk:** **25 GB**.
   **Finish**. Adapter 1 is on **NAT**.
3. **Start** it. In the Ubuntu installer, keep the defaults and press **Done** on each screen, except:
   - **Profile:** **Your name** `Lab`, **Your server's name** `ubuntu-server`, **Pick a username** `lab`, and a
     password you choose.
   - **SSH:** tick **Install OpenSSH server**.
   - **Featured server snaps:** tick none.
4. When it says **Reboot Now**, press **Enter**. If it asks you to remove the installation medium, press **Enter**
   again (VirtualBox takes the ISO out by itself).
5. Log in as `lab`. Fetch `lab-address.sh` and give the server its lab address:

```bash
curl -fsSLO https://raw.githubusercontent.com/marbendill/how-to-lab/main/hacking_lab/lab-address.sh
sudo bash lab-address.sh 10.37.129.20
hostnamectl hostname
ip -br -4 addr
```

**It worked if** `lab-address.sh` prints `lab-address: 10.37.129.20/24 on` and the name of the network card
(`enp0s5` in Parallels, where it was tested; VirtualBox usually calls it `enp0s3`), `hostnamectl` prints
`ubuntu-server`, and `ip` shows `10.37.129.20/24` next to the NAT address on that card. The address stays when
the server restarts, and DHCP stays on as well, so it keeps the internet until you cut the cable.

### B6. Make the target

This is the chapter **"Make a target"**.

1. Shut the server down: `sudo poweroff`.
2. In VirtualBox, right-click `ubuntu-server`, **Clone…**. **Name:** `target`. **MAC Address Policy:**
   **Generate new MAC addresses for all network adapters**. Clone type **Full clone**. **Finish**.
3. Start `target`, log in as `lab`, and run the script (it needs the internet, which the clone still has):

```bash
curl -fsSLO https://raw.githubusercontent.com/marbendill/how-to-lab/main/hacking_lab/make-vulnerable.sh
sudo bash make-vulnerable.sh
```

**It worked if** you see the seven steps and the open ports shown in [A8](#a8-make-the-target). After it, the
machine's name is `target` and its lab address is `10.37.129.30`. Start `ubuntu-server` again.

### B7. Cut the cable

This is the chapter **"Cut the cable"**. For **each** of the four VMs (`Kali Linux`, `Windows 11`, `ubuntu-server`,
`target`): select it, **Settings > Network > Adapter 1**, set **Attached to: Internal Network**, type the **Name**
`hacklab` (the same name on all four, typed the same way), and click **OK**. If VirtualBox greys the setting out,
shut that VM down first.

The Internal Network has no DHCP, no DNS and no route to your PC, so the leak the video closes in Parallels does
not exist here. Give Kali and Windows their fixed addresses. **Kali**, in its terminal, in the `hacking_lab`
folder:

```bash
sudo ./setup.sh
```

**It worked if** it prints `setup: kali is 10.37.129.10/24 on eth0, no gateway, IPv6 off; /etc/hosts has windows, ubuntu-server, target`.

**Windows:** right-click **Start**, choose **Terminal (Admin)**, and run:

```
netsh int ip set address Ethernet static 10.37.129.11 255.255.255.0
netsh int ip show addresses Ethernet
```

**It worked if** it shows `DHCP enabled: No` and `IP Address: 10.37.129.11`. If `netsh` cannot find `Ethernet`,
run `netsh int ip show config`, find your card's name in quotes, and use that name instead.

---

## Step 10. Check the lab with verify.sh

Both paths. This is the chapter **"Prove nothing gets out"**, as one script.

**Find your router.** `verify.sh` checks that your home router cannot be reached, so it needs its address.

- **Mac:** in the Mac's Terminal, `route -n get default | grep gateway`.
- **Windows:** in a terminal, `ipconfig`, and read **Default Gateway**.

It is usually something like `192.168.1.1` or `192.168.0.1`. Then, in **Kali**, in the `hacking_lab` folder,
with your router's address:

```bash
sudo ./verify.sh 192.168.1.1
```

**It worked if** every line says `PASS` and the last line says `all checks passed`:

```
-- the lab works
PASS  target answers a ping
PASS  ubuntu-server answers a ping
PASS  windows answers at its network card
PASS  target: DVWA login page (HTTP 200)
PASS  target: anonymous FTP
-- nothing gets out
PASS  no default route (no way off the lab network)
PASS  the hypervisor host 10.37.129.2 does not answer
PASS  your home router 192.168.2.1 is unreachable
PASS  the internet (1.1.1.1) is unreachable
PASS  the hypervisor's DNS 10.37.129.1 does not answer
PASS  no DNS server answers
PASS  a web page by name cannot be reached
all checks passed
```

That is the video's lab, whose router is `192.168.2.1`: your router line shows your own address.

---

## Step 11. Take the clean-lab snapshots

This is the chapter **"Snapshot and reset"**. With all four VMs running and checked, take a snapshot of each,
named `clean-lab`.

**Path A (Parallels)**, in the Mac's Terminal:

```bash
prlctl snapshot "Kali Linux" --name clean-lab
prlctl snapshot "Windows 11" --name clean-lab
prlctl snapshot ubuntu-server --name clean-lab
prlctl snapshot target --name clean-lab
```

**It worked if** each prints `The snapshot with id {…} has been successfully created.`

**Path B (VirtualBox):** in each VM's window, **Machine > Take Snapshot…**, name it `clean-lab`, click **OK**.

A snapshot taken while a VM runs also keeps its memory: going back to it brings the VM back running, exactly as it
was, network card included.

---

## Exercises

Each exercise matches a chapter of the video, in the video's order. Type the Kali commands in Kali's terminal.
Kali prompts in the video read `root@kali`; as your own user, put `sudo` in front where shown. The latency and
time numbers in your output will differ; the rest should match.

### 1. A lab that can't get out

```bash
sudo nmap target
ping -c 2 1.1.1.1
```

**Expected:** the target's five open ports, then no way out:

```
PORT    STATE SERVICE
21/tcp  open  ftp
22/tcp  open  ssh
80/tcp  open  http
139/tcp open  netbios-ssn
445/tcp open  microsoft-ds
```

and `ping: connect: Network is unreachable`. Nmap also prints `Unable to determine any DNS servers` twice: right,
the lab has none.

### 2. The rule

No commands: **only hack what you own**. Every machine here is yours, on your own computer, with no way out. The
day you point these tools anywhere else, you need written permission from whoever owns it.

### 3. Create an Ubuntu server

You did this in [A7](#a7-create-the-ubuntu-server) or [B5](#b5-create-the-ubuntu-server). **Expected:**
`hostnamectl hostname` prints `ubuntu-server`, and `ip -br -4 addr` shows `10.37.129.20/24`.

### 4. Make a target

You did this in [A8](#a8-make-the-target) or [B6](#b6-make-the-target). Read the top of the script again
(`head -9 make-vulnerable.sh`): FTP with anonymous login, SSH with `admin` / `password`, an SMB share guests can
write to, and DVWA at security level low.

### 5. Cut the cable

You did this in [A9](#a9-cut-the-cable) or [B7](#b7-cut-the-cable). On Path A the expected results are there:
`2 received` before the Mac is cut off, `100% packet loss` after, the DNS answer (`status: NOERROR`) before DHCP
is off and `no servers could be reached` after.

### 6. Prove nothing gets out

`verify.sh` did this in [Step 10](#step-10-check-the-lab-with-verifysh). By hand, as in the video. Inside:

```bash
ip route
ping -c 1 -W 2 target
ping -c 1 -W 2 ubuntu-server
sudo arping -c 1 -w 2 -I eth0 windows
```

**Expected:** `ip route` has one line, `10.37.129.0/24 dev eth0 proto kernel scope link src 10.37.129.10 metric 100`,
and no `default` line. `64 bytes from target (10.37.129.30)`, `64 bytes from ubuntu-server (10.37.129.20)`, and
from Windows `1 packets transmitted, 1 packets received,   0% unanswered`. Windows answers `arping` but not `ping`:
its firewall drops ping on an unknown network.

Outside (use your own router's address):

```bash
ping -c 1 -W 2 10.37.129.2
ping -c 1 -W 2 192.168.1.1
ping -c 1 -W 2 1.1.1.1
curl -sS -m 5 https://example.com
dig +time=2 +tries=1 example.com
```

**Expected:** the host `10.37.129.2`: `1 packets transmitted, 0 received, 100% packet loss`. The router and the
internet: `ping: connect: Network is unreachable`. The web page: `curl: (6) Could not resolve host: example.com`.
DNS: `;; no servers could be reached`.

### 7. Snapshot and reset

You took the snapshots in [Step 11](#step-11-take-the-clean-lab-snapshots). Now break the target and bring it
back. In Kali:

```bash
curl -s -o /dev/null -w '%{http_code}\n' http://target/dvwa/login.php
```

**Expected:** `200`, the DVWA login page is there. Break it, by deleting DVWA from the target:

- **Path A**, Mac's Terminal: `prlctl exec target rm -rf /var/www/html/dvwa`
- **Path B**, in the target's window (user `lab`): `sudo rm -rf /var/www/html/dvwa`

Run the same `curl` in Kali: **Expected:** `404`, gone. Now reset the target:

- **Path A**, in this folder in the Mac's Terminal: `./reset.sh target`.
  **It worked if** it prints `reset: target is back at clean-lab`. (The video switched the snapshot with
  `prlctl snapshot-switch target --id {…}`; `reset.sh` finds the id for you.)
- **Path B:** close the target's window and choose **Power off the machine**. In VirtualBox, select `target`,
  open its **Snapshots** list, select `clean-lab`, click **Restore**, untick **Create a snapshot of the current
  machine state**, and click **Restore**. Then **Start** it.

Run the `curl` once more: **Expected:** `200`. DVWA is back.

### 8. First look at the target

```bash
sudo nmap -sV target
```

**Expected:** the services and their versions, as in the video:

```
PORT    STATE SERVICE     VERSION
21/tcp  open  ftp         vsftpd 3.0.5
22/tcp  open  ssh         OpenSSH 10.2p1 Ubuntu 2ubuntu3.8 (Ubuntu Linux; protocol 2.0)
80/tcp  open  http        Apache httpd 2.4.66 ((Ubuntu))
139/tcp open  netbios-ssn Samba smbd 4
445/tcp open  netbios-ssn Samba smbd 4
```

The versions can be newer if Ubuntu updated a package after the video. Every one of these is a future episode.

---

## Every time you come back to the lab

**Path A (Parallels):** in this folder in the Mac's Terminal,

```bash
./reset.sh
```

brings all four VMs back to `clean-lab`, running. **It worked if** it prints four lines, one per VM, like
`reset: target is back at clean-lab` (about ten seconds in the video's lab). `./reset.sh target` resets one VM.
When you are done, shut the VMs down in Parallels' **Control Center**, or `prlctl stop target` (and the same for
the others).

**Path B (VirtualBox):** for each VM, select it, open its **Snapshots** list, select `clean-lab`, **Restore**, then
**Start**. When you are done, close each VM's window and choose **Power off the machine**.

Then run `sudo ./verify.sh <your router>` in Kali.

---

## Troubleshooting

| What you see | What to do |
|---|---|
| `prlctl: command not found` | You have Parallels Desktop Standard. The command-line tools need Pro or Business. Or take Path B |
| `prlctl exec` fails with `PRL_ERR_IO_STOPPED` | The VM is not running. `prlctl start <name>`, wait for it to boot, and try again |
| `prlctl list ubuntu-server` still says `running` after 30 minutes | Open the VM's window in Parallels and look: the installer is waiting for something. Check that `make-iso.sh` ended with `make-iso: wrote …` and that `cdrom0` is `ubuntu.iso` |
| `prlctl exec ubuntu-server …` fails after the install | Parallels Tools installs on the first start and needs the internet: the VM must still be on **Shared** (A7). Wait a few minutes after the start |
| Ubuntu shows no `10.37.129.x` address | The lab address lives in `/etc/systemd/network/05-lab.network`. Run `sudo ./lab-address.sh 10.37.129.20` (on `target`, `.30`) again. It is not in netplan on purpose: Parallels Tools rewrites netplan's file so that networkd cannot read it |
| `make-vulnerable.sh` stops at `[2/7]` with `failed:` | The target has no internet. It must still be on Shared (Parallels) or NAT (VirtualBox). Fix that, then run the script again |
| In Kali, `ping 10.37.129.2` still answers after the cut | The Mac is still on Host-Only: `prlsrvctl net set Host-Only --connect-host-to-net off` |
| `dig @10.37.129.1 example.com` still answers (`status: NOERROR`) | Host-Only's DHCP is still on, and with it Parallels' DNS: `prlsrvctl net set Host-Only --dhcp-server off --dhcp6-server off` |
| Kali has no address after the cut | DHCP is gone, so Kali needs its fixed one: `sudo ./setup.sh` |
| Windows shows a `169.254.x.x` address | Windows fell back to DHCP. Run the `netsh … static 10.37.129.11 …` command again. The fixed address then survives a restart |
| `ping windows` gets no answer | Normal: Windows' firewall drops ping on the lab network. Use `sudo arping -c 1 -w 2 -I eth0 windows` |
| You switched the Mac back on with `--connect-host-to-net on` and `ping 10.37.129.2` still fails | A Parallels quirk: the Mac's side of Host-Only keeps no address after off then on. Quit Parallels Desktop, run `prlsrvctl shutdown` in Terminal, and open Parallels again |
| `reset: … has no snapshot named clean-lab` | Take the snapshots first (Step 11). The name must be exactly `clean-lab` |
| A VM comes back **stopped** after a reset | Its snapshot was taken while it was off. Start it, then take `clean-lab` again while it runs |
| A `verify.sh` line says `FAIL` | The lines under it show what the command printed. A lab-machine check: is that VM running, on the lab network, with its address? A "nothing gets out" check: redo the cut (A9 or B7) |
| `verify: Kali has no address in 10.37.129.0/24` | Run `sudo ./setup.sh` in Kali first |
| VirtualBox: `VT-x is not available` or `AMD-V is disabled` | Switch virtualization on in your BIOS. See Step 0 |
| VirtualBox: the VMs do not see each other | All four adapters must be **Internal Network** with exactly the same name, `hacklab` |

---

## Removing everything

**Path A (Parallels).** Delete the two VMs this guide created, and put Host-Only back the way it was:

```bash
prlctl stop target
prlctl delete target
prlctl stop ubuntu-server
prlctl delete ubuntu-server
prlsrvctl net set Host-Only --connect-host-to-net on --dhcp-server on --dhcp6-server on
rm -r /Users/Shared/lab
brew uninstall xorriso
```

If Kali and Windows were made only for this lab, remove them too: right-click each in the **Control Center** and
choose **Remove**, then **Move to Trash**. If you keep them, delete their `clean-lab` snapshots in **Actions >
Manage Snapshots…** and set **Hardware > Network > Source** back to **Shared Network**. After switching the Mac
back on, see the Host-Only quirk in [Troubleshooting](#troubleshooting).

**Path B (VirtualBox).** For each VM you made for this lab: power it off, right-click it, **Remove…**, then
**Delete all files**. The Internal Network `hacklab` disappears with its last VM. To keep Kali or Windows instead,
delete their `clean-lab` snapshot and set **Adapter 1** back to **NAT**.

Then delete the downloads (the ISOs, the Kali `.7z`) and this folder.

---

## What each file is

| File | What it does | Where it runs |
|---|---|---|
| `README.md` | This guide | |
| `make-iso.sh` | Path A: makes a copy of the Ubuntu Server installer that installs `ubuntu-server` with no questions | Mac |
| `autoinstall/autoinstall.yaml.in` | The answer file `make-iso.sh` puts on that disc: user `lab`, SSH, the lab address `10.37.129.20`, Parallels Tools on first start | inside the installer |
| `lab-address.sh` | Path B: gives an Ubuntu VM its fixed lab address (`sudo bash lab-address.sh 10.37.129.20`) | ubuntu-server |
| `make-vulnerable.sh` | Turns a clone of the server into `target`: new name and address `10.37.129.30`, weak FTP, SSH, SMB and DVWA | target |
| `setup.sh` | Kali's one-time setup on the lab network: address `10.37.129.10`, no gateway, no DNS, IPv6 off, the lab names in `/etc/hosts` | Kali |
| `verify.sh` | Checks that the lab works and that nothing gets out, `PASS` or `FAIL` per check | Kali |
| `reset.sh` | Path A: puts VMs back to their `clean-lab` snapshot (`./reset.sh target`, or none for all four) | Mac |
