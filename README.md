# Paper 26.3 Survival Server (All-in-One Docker Image)

A self-contained Paper `26.3` survival server with Vanilla Tweaks already baked in (no external downloads needed at startup):

- **Minecraft / Paper:** `26.3` (Java 25, MeowIce JVM flags, LZ4 chunk compression)
- **Datapacks & Crafting Tweaks:** Vanilla Tweaks `8x7CQs` (more bricks, more stairs, more bark, more trapdoors) and `iXpC63` (timber, graves)
- **Resource Pack:** Vanilla Tweaks `YwutNs` served directly from the container on port `8081`
- **Graceful Shutdown:** `STOP_DURATION=60` so `/stop` and `docker stop -t 65` save all worlds cleanly without corruption
- **World Seed:** Random by default on first start, or configurable via `-e SEED=...`

Docker Hub image: `galahanorg/minecraft-home:latest` (also tagged `galahanorg/minecraft-home:26.3`)
GitHub Container Registry: `ghcr.io/java-idl/minecraft-home:latest` (or download the `.tar.gz` image archive from GitHub Releases)

---

## Option 1: Single Docker Image (Recommended, Simplest)

### Basic Run (Random Seed)
```powershell
docker run -d `
  --name mc-home `
  --restart on-failure `
  --stop-timeout 65 `
  -p 25565:25565 `
  -p 8081:8081 `
  -e EULA=TRUE `
  -v "${PWD}/data:/data" `
  galahanorg/minecraft-home:latest
```

### Run With a Custom Seed & ZeroTier / LAN IP
```powershell
docker run -d `
  --name mc-home `
  --restart on-failure `
  --stop-timeout 65 `
  -p 25565:25565 `
  -p 8081:8081 `
  -e EULA=TRUE `
  -e SEED=my-custom-seed `
  -e RESOURCE_PACK_HOST=<YOUR_ZEROTIER_OR_LAN_IP> `
  -e MEMORY=6G `
  -v "${PWD}/data:/data" `
  galahanorg/minecraft-home:latest
```

On Linux / macOS bash, replace `` ` `` line continuations with `\` and `"${PWD}/data:/data"` with `"$(pwd)/data:/data"`.

### Important Configuration Variables

| Variable | Default | Description |
| --- | --- | --- |
| `EULA` | (required) | Set to `TRUE` to accept the Minecraft EULA |
| `SEED` | empty (random) | World seed used when generating a new world (ignored if `/data/home` already exists) |
| `RESOURCE_PACK_HOST` | `localhost` | Your ZeroTier, LAN, or public IP/domain so friends download the resource pack from port `8081` |
| `RESOURCE_PACK_PORT` | `8081` | Port advertised in `RESOURCE_PACK` URL and used by the built-in resource pack server |
| `RESOURCE_PACK_SERVER_ENABLED` | `true` | Set to `false` if you host the resource pack externally via `RESOURCE_PACK` |
| `RESOURCE_PACK` | auto | Full custom resource pack URL (overrides `RESOURCE_PACK_HOST`) |
| `MEMORY` | `4G` | JVM heap size (e.g. `4G`, `6G`) |
| `ONLINE_MODE` | `true` | Set to `false` only if playing offline / without Mojang auth |
| `DIFFICULTY` | `hard` | `peaceful`, `easy`, `normal`, or `hard` |
| `MOTD` | `Paper 26.3 Survival Server` | Server list message |
| `LEVEL` | `home` | World folder name under `/data` |

---

## Console & Graceful Stop

Attach to the live Minecraft console (`Ctrl+C` or `Ctrl+P`, `Ctrl+Q` detaches without stopping):
```powershell
docker attach --sig-proxy=false mc-home
```

Or run an RCON command:
```powershell
docker exec -it mc-home rcon-cli
```

To stop the server without world corruption:
- Type `stop` inside the console or RCON. With `--restart on-failure` (or `restart: on-failure`), the container exits cleanly and stays stopped.
- Or stop from Docker with enough grace time to flush all chunks:
  ```powershell
  docker stop -t 65 mc-home
  ```

---

## Easiest Multiplayer Setup: ZeroTier (Recommended)

ZeroTier creates a private virtual LAN between you and your friends without router port forwarding or CGNAT issues.

### Download & Install ZeroTier One
- **WinGet (Windows):**
  ```powershell
  winget install --id=ZeroTier.ZeroTierOne -e
  ```
- **Official Download Page:** https://www.zerotier.com/download/
- **Direct Windows Installer (MSI v1.16.2):** https://download.zerotier.com/RELEASES/1.16.2/dist/ZeroTierOne.msi

### Host Setup
1. Install ZeroTier One and sign in at https://my.zerotier.com/.
2. Click **Create A Network** (leave it **Private**) and copy the 16-character **Network ID**.
3. Open ZeroTier One from the system tray -> **Join New Network...** -> paste the Network ID.
4. In ZeroTier Central, go to **Members**, check **Auth?** next to your PC, and note your **Managed IP** (for example `10.147.x.x`).
5. Start the container with `-e RESOURCE_PACK_HOST=<YOUR_ZEROTIER_IP>` (and allow TCP ports `25565` and `8081` in Windows Firewall if prompted).

### Friend Setup
1. Install ZeroTier One (`winget install --id=ZeroTier.ZeroTierOne -e` or from https://www.zerotier.com/download/).
2. Join the same 16-character **Network ID**.
3. Ask the host to check **Auth?** next to their device in ZeroTier Central.
4. Open Minecraft **26.3** -> **Multiplayer** -> **Add Server / Direct Connect** -> `<HOST_ZEROTIER_IP>:25565`.

---

## Option 2: Docker Compose Setup (From Source + Optional World Backup)

This repository also includes the Compose setup (`docker-compose.yml`, `Dockerfile`, `packs/`, `console.ps1`) and a saved world backup (`world-data.zip`, seed `blue`).

### Restore `world-data.zip` (Optional)
**Windows (PowerShell):**
```powershell
Expand-Archive -Path .\world-data.zip -DestinationPath .\data -Force
```

**Linux / macOS:**
```bash
unzip -o world-data.zip -d ./data
```

### Start With Compose
Create `.env` if friends connect remotely:
```env
RESOURCE_PACK_URL=http://<YOUR_ZEROTIER_OR_LAN_IP>:8081/resourcepack.zip
```
Then run:
```powershell
docker compose up -d
```

Use `.\console.ps1` (or `.\console.ps1 -Rcon` / `.\console.ps1 -Logs`) to manage the Compose `home` container, and `stop` in console or `docker compose stop mc` to shut down gracefully.

---

## Building the Standalone Image Yourself

```powershell
docker build -f Dockerfile.standalone -t galahanorg/minecraft-home:26.3 -t galahanorg/minecraft-home:latest .
```

## GitHub Releases (Actions)

`.github/workflows/release.yml` automatically builds `Dockerfile.standalone`, pushes to GHCR (`ghcr.io/java-idl/minecraft-home`), and attaches `minecraft-home-<version>-docker-image.tar.gz` + `.sha256` to a GitHub Release whenever a `v*` tag is pushed (or via **Actions -> Release Docker Image -> Run workflow**).

To load a downloaded release archive offline:
```powershell
docker load -i minecraft-home-26.3-docker-image.tar.gz
```
