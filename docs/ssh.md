# SSH Setup

JDVM includes an optional SSH server. Use it to work with JDVM from another computer, for example with
[JetBrains Gateway](https://www.jetbrains.com/remote-development/gateway/), Visual Studio Code Remote - SSH,
or a plain terminal.

The SSH server is **disabled by default**. Enable it only if you need to connect to JDVM from another computer.

> [!NOTE]
> You don't need SSH to run graphical applications. JDVM already shows them on your desktop
> through X11/WSLg.

## :pushpin: How it works

In this guide, the **host** is the computer that runs JDVM (with Docker Desktop on Windows or Docker Engine on Linux).
The **client** is the computer you connect from.

```
 Client                        Host                           JDVM container
 ┌──────────────────┐          ┌──────────────────┐           ┌──────────────────┐
 │ JetBrains Gateway│   SSH    │                  │  -p 2222  │                  │
 │ ssh / VS Code    │ ───────► │ <host-ip>:2222   │ ────────► │ sshd :22         │
 └──────────────────┘          └──────────────────┘   :22     └──────────────────┘
```

Two things are required to connect to JDVM:

* `--env SSH_SERVER=true`: starts the SSH server inside JDVM.
* `-p 2222:22`: publishes the SSH server on port `2222` of the host, so other computers can reach it.

Only public key authentication is allowed:

* Password and keyboard-interactive logins are disabled.
* Only the `dev` user can log in. Root login is disabled.

## :pushpin: 1. Enable the SSH server

Add the following two options to the `docker container run` command in
[restart.bat](../support-scripts/restart.bat), [restart-with-wayland.bat](../support-scripts/restart-with-wayland.bat)
or [restart.sh](../support-scripts/restart.sh):

```diff
 docker container run --privileged -d ^
     --name "%CONTAINER_NAME%" ^
     --hostname "%CONTAINER_NAME%" ^
-    -p 80:80 -p 443:443 ^
+    -p 80:80 -p 443:443 -p 2222:22 ^
+    --env SSH_SERVER=true ^
     --mount source=home,target=/home/dev ^
```

Then run the script to recreate the container.

> [!TIP]
> If port `2222` is already in use on the host, choose another host port, e.g. `-p 2200:22`, and use it in all
> commands below.

Open a terminal in JDVM and check that the SSH server is running:

```shell
systemctl is-active ssh
```

The command should print `active`.

## :pushpin: 2. Allow incoming connections on the host

Other computers must be able to reach port `2222` on the host.

### Windows

Docker Desktop publishes the port on Windows. Allow it in Windows Defender Firewall. Run this command in PowerShell
**as Administrator**:

```powershell
New-NetFirewallRule -DisplayName "JDVM SSH" -Direction Inbound -Protocol TCP -LocalPort 2222 -Action Allow -Profile Private
```

`-Profile Private` allows connections only on networks marked as **Private** in Windows settings, such as your home or
office network. It blocks them on public networks such as hotel or airport Wi-Fi.

To allow connections only from one client computer, add `-RemoteAddress <client-ip>` to the command.

### Linux

Docker adds its own firewall rules for published ports. They usually take effect **before** `ufw` or `firewalld`
rules, so a published port may be reachable even if your firewall seems to block it. To limit who can connect, either
publish the port only on one network interface, e.g. `-p 192.168.1.50:2222:22`, or add rules to the `DOCKER-USER`
chain (see [Docker packet filtering and firewalls](https://docs.docker.com/engine/network/packet-filtering-firewalls/)).

### Find the host IP address

Clients connect to the IP address of the host:

* **Windows**: run `ipconfig` and look for `IPv4 Address` of the active network adapter
* **Linux**: run `hostname -I`

The examples below use `192.168.1.50` as the host IP address.

## :pushpin: 3. Create an SSH key on the client

Run this command on the **client**. It works in PowerShell on Windows 10/11, and in a terminal on macOS and Linux:

```shell
ssh-keygen -t ed25519 -f ~/.ssh/jdvm -C "jdvm"
```

When asked, enter a **passphrase**. It protects the key if someone copies it from your computer.

This creates two files:

* `~/.ssh/jdvm`: the **private key**. Keep it secret and never copy it to another computer.
* `~/.ssh/jdvm.pub`: the **public key**. This is the file you add to JDVM in the next step.

On Windows, `~` means `C:\Users\<your-user>`.

## :pushpin: 4. Authorize the key in JDVM

JDVM only accepts keys listed in `~/.ssh/authorized_keys`. Password login is disabled, so `ssh-copy-id` won't work.
Add the public key by hand instead.

1. Copy the content of `jdvm.pub` from the client. It is a single line that starts with `ssh-ed25519`.
2. Open a terminal in JDVM and add that line to `authorized_keys`:

   ```shell
   echo "ssh-ed25519 AAAA... jdvm" >> ~/.ssh/authorized_keys
   ```

> [!TIP]
> You can also copy `jdvm.pub` to the `shared` folder on the host (mounted in JDVM as `/mnt/shared`), then run:
> `cat /mnt/shared/jdvm.pub >> ~/.ssh/authorized_keys`

To authorize more clients, add one line per public key. To revoke access, delete that key's line.

## :pushpin: 5. Connect from the client

### First connection and host key verification

Run this command on the client:

```shell
ssh -i ~/.ssh/jdvm -p 2222 dev@192.168.1.50
```

The first time you connect, SSH shows the **host key fingerprint** of JDVM and asks if you trust it. To make sure you
connect to your JDVM and not another machine, run this command in JDVM:

```shell
sudo ssh-keygen -lf ~/.config/jdvm/ssh-host-keys/ssh_host_ed25519_key.pub
```

Compare its output with the fingerprint shown by the client. Type `yes` only if they match.

### SSH config (recommended)

To avoid typing the address, port, user and key every time, add an entry to `~/.ssh/config` on the client:

```
Host jdvm
    HostName 192.168.1.50
    Port 2222
    User dev
    IdentityFile ~/.ssh/jdvm
    IdentitiesOnly yes
```

Now you can connect with:

```shell
ssh jdvm
```

## :pushpin: 6. Connect with JetBrains Gateway

1. Install [JetBrains Gateway](https://www.jetbrains.com/remote-development/gateway/) on the client, or open
   **File | Remote Development** in a JetBrains IDE.
2. Select **SSH** and click **New Connection**.
3. Enter the connection details:
    * **Username**: `dev`
    * **Host**: `192.168.1.50`
    * **Port**: `2222`
4. For **Authentication type**, select **Key pair (OpenSSH or PuTTY)** and choose the private key `~/.ssh/jdvm`.
   If you created the [SSH config](#ssh-config-recommended) entry, you can select **OpenSSH config and
   authentication agent** instead.
5. Click **Check Connection and Continue**, then confirm the host key fingerprint as described in
   [First connection and host key verification](#first-connection-and-host-key-verification).
6. Choose the IDE and the project directory in JDVM, e.g. `/home/dev/projects/my-project`, and click
   **Download IDE and Connect**.

Gateway downloads the IDE backend into the home directory of JDVM, so it is kept when the container is recreated.
JDVM needs internet access for this download.

## :pushpin: Host keys

The host key identifies JDVM to clients. On the first connection, clients save it to their `known_hosts` file. On every
later connection, they check that the server still presents the same key. If it changes, SSH refuses to connect and
warns about a possible attack.

The restart scripts recreate the container each time they run. If JDVM created a new host key every time, clients
would see this warning after every restart. To avoid it, JDVM creates an ed25519 host key **once**, the first time the
SSH server is enabled, and stores it in the persistent home volume:

```
/home/dev/.config/jdvm/ssh-host-keys/
├── ssh_host_ed25519_key        (private key, readable only by root)
└── ssh_host_ed25519_key.pub
```

The private host key is stored in the `home` volume, so **anyone with access to that volume or its backups can
pretend to be your JDVM**. Protect the volume like any other secret.

### Change the host key

You may want a new host key, for example if a backup of the home volume was shared or lost.

1. Delete the old key in JDVM: `sudo rm -rf ~/.config/jdvm/ssh-host-keys`
2. Recreate the container with the restart script. JDVM creates a new key on startup.
3. On every client, remove the old key from `known_hosts`:

   ```shell
   ssh-keygen -R "[192.168.1.50]:2222"
   ```

4. Connect again and verify the new fingerprint.

## :pushpin: Disable the SSH server

Remove `-p 2222:22` and `--env SSH_SERVER=true` from the restart script and run it again. The SSH server is disabled
on the next start.

## :pushpin: Security recommendations

The `dev` user can run any command as root (`sudo`), and JDVM runs as a privileged container. This means
**anyone who can log in over SSH has full control of JDVM, and effectively of the host**. Keep access limited:

* **Don't expose port `2222` to the internet**, e.g. through port forwarding on your router. To connect from outside
  your local network, use a VPN such as [WireGuard](https://www.wireguard.com/) or
  [Tailscale](https://tailscale.com/), and connect through it.
* Use a dedicated key for JDVM and protect it with a passphrase.
* Limit the firewall rule to trusted networks or client IP addresses (see step 2, "Allow incoming connections on the
  host").
* Check `~/.ssh/authorized_keys` regularly and remove keys you no longer use.
* Enable the SSH server only while you need it.

JDVM applies the following SSH server settings
([/etc/jdvm-config/sshd.conf](../src/jdvm-docker/src/main/docker/etc/jdvm-config/sshd.conf)):

| Setting                           | Value                      |
|-----------------------------------|----------------------------|
| Authentication                    | Public key only            |
| Allowed users                     | `dev`                      |
| Root login                        | Disabled                   |
| Host key                          | ed25519                    |
| Max authentication attempts       | 3 per connection           |
| Login grace time                  | 30 seconds                 |
| X11 forwarding                    | Disabled                   |
| TCP port forwarding               | Enabled (required by IDEs) |

To change a setting, create a file in `/etc/ssh/sshd_config.d/` whose name sorts before `00-jdvm.conf`.
The SSH server uses the **first** value it reads for each setting, so files earlier in that order take precedence.
Files in `/etc` are not persistent, so this change is lost when the container is recreated.

## :pushpin: Troubleshooting

### `Connection refused` or `Connection timed out`

* Check that both `-p 2222:22` and `--env SSH_SERVER=true` are in the restart script and that the container was
  recreated.
* On the host, run `docker port jdvm` and check that it shows `22/tcp -> 0.0.0.0:2222`.
* In JDVM, run `systemctl status ssh` and check that the service is `active (running)`.
* Check the host firewall (see step 2, "Allow incoming connections on the host").
* Check that the client and the host are on the same network, or connected through a VPN.

### `Permission denied (publickey)`

* Check that the public key is in `~/.ssh/authorized_keys` in JDVM, one key per line.
* Check that the client uses the matching private key (`-i ~/.ssh/jdvm` or `IdentityFile` in `~/.ssh/config`).
* Check the file permissions in JDVM. The SSH server ignores `authorized_keys` if other users can write to it or to its
  directory:

  ```shell
  chmod 700 ~/.ssh && chmod 600 ~/.ssh/authorized_keys
  ```

* Read the server log in JDVM: `sudo journalctl -u ssh -e`

### `WARNING: REMOTE HOST IDENTIFICATION HAS CHANGED!`

The host key of JDVM changed. This happens if you deleted the `home` volume or the
`~/.config/jdvm/ssh-host-keys` directory. Before you continue, compare the new fingerprint with the one shown in JDVM
(see [First connection and host key verification](#first-connection-and-host-key-verification)). If you are sure that
the change is expected, remove the old key on the client:

```shell
ssh-keygen -R "[192.168.1.50]:2222"
```
