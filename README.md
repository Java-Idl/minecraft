# Home Minecraft Server (Paper 26.3)

Simple Docker Compose setup for a Paper `26.3` survival server (`home`) with:
- **Zero-refetch local Vanilla Tweaks** (`packs/`):
  - Crafting Tweaks (`8x7CQs`, MC 26.3) & Datapacks (`iXpC63`: `timber`, `graves`) in `packs/datapacks/`
  - Resource Pack (`YwutNs`, MC 26.3) in `packs/resourcepacks/resourcepack.zip`, served locally by an `nginx:alpine` sidecar on port `8081`
- **WARP SOCKS5 proxy** (`warp-proxy`) for Paper/Mojang downloads
- **Graceful stop** (`restart: on-failure`, `stop_grace_period: 65s`, `STOP_DURATION: "60"`) so `/stop` in console exits cleanly without restarting or corrupting chunks
- **World & config backup**: `world-data.zip` (world `home`, seed `blue`, Paper/server configs)

---

## Files Included

| Path | Purpose |
| --- | --- |
| `docker-compose.yml` | Defines `warp-proxy`, `paper-bootstrap`, `resource-pack` (Nginx), and `mc` (`itzg/minecraft-server:latest`) |
| `Dockerfile` | Builds `paper-bootstrap` to download and SHA-256 verify Paper `26.3` |
| `console.ps1` | PowerShell helper to attach to console, open RCON, or tail logs |
| `packs/datapacks/` | Pre-downloaded Vanilla Tweaks datapacks & crafting tweaks |
| `packs/resourcepacks/resourcepack.zip` | Pre-downloaded Vanilla Tweaks resource pack |
| `world-data.zip` | Saved `home` world + `config/`, `server.properties`, `bukkit.yml`, `spigot.yml`, etc. |

---

## Quick Start

### 1. (Optional) Restore the included world & configs
If `./data` does not exist yet and you want to continue from the included `world-data.zip`:

**Windows (PowerShell):**
```powershell
Expand-Archive -Path .\world-data.zip -DestinationPath .\data -Force
```

**Linux / macOS:**
```bash
unzip -o world-data.zip -d ./data
```

### 2. Set the Resource Pack URL for remote players
By default, `docker-compose.yml` uses `http://localhost:8081/resourcepack.zip`. For friends connecting over ZeroTier or LAN, create a `.env` file (ignored by git) with your ZeroTier/LAN IP:
```env
RESOURCE_PACK_URL=http://<YOUR_HOST_IP>:8081/resourcepack.zip
```

### 3. Start the server
```powershell
docker compose up -d
```
Paper `26.3` will be downloaded by `paper-bootstrap` on first boot (if `./data/paper.jar` is missing) and all packs in `packs/datapacks/` will load automatically.

### 4. Console & Graceful Stop
- Attach to live console: `.\console.ps1` (press `Ctrl+C` to detach without stopping)
- Open RCON prompt: `.\console.ps1 -Rcon`
- Follow logs: `.\console.ps1 -Logs`
- **Graceful stop:** type `stop` in the console/RCON (stays stopped cleanly), or run:
  ```powershell
  docker compose stop mc
  ```
  To stop all containers:
  ```powershell
  docker compose down
  ```

---

## Easiest Multiplayer Setup: ZeroTier (Recommended)

ZeroTier creates a private virtual LAN between you and your friends without router port forwarding or dealing with CGNAT.

### Download & Install ZeroTier One
- **WinGet (Windows):**
  ```powershell
  winget install --id=ZeroTier.ZeroTierOne -e
  ```
- **Official Download Page:** https://www.zerotier.com/download/
- **Direct Windows MSI (v1.16.2):** https://download.zerotier.com/RELEASES/1.16.2/dist/ZeroTierOne.msi

### Setup Guide

#### On the Host PC (running the server)
1. Install ZeroTier One and create a free account at https://my.zerotier.com/.
2. Click **Create A Network** (keep Access Control set to **Private**) and copy the 16-character **Network ID**.
3. Open ZeroTier One from the Windows system tray -> **Join New Network...** -> paste the Network ID.
4. In ZeroTier Central (`my.zerotier.com`), scroll to **Members**, check **Auth?** next to your PC, and note its **Managed IP** (e.g. `10.147.x.x`).
5. Create `.env` in this folder so players download the resource pack over ZeroTier:
   ```env
   RESOURCE_PACK_URL=http://<YOUR_ZEROTIER_IP>:8081/resourcepack.zip
   ```
6. Start/update the server:
   ```powershell
   docker compose up -d
   ```
7. If Windows Firewall prompts, allow Docker/incoming connections (or allow TCP ports `25565` and `8081` on the ZeroTier network).

#### For Friends (joining the server)
1. Install ZeroTier One (`winget install --id=ZeroTier.ZeroTierOne -e` or from https://www.zerotier.com/download/).
2. Join the same 16-character **Network ID** in ZeroTier One.
3. Ask the host to check **Auth?** next to their device in ZeroTier Central.
4. Launch Minecraft **26.3** -> **Multiplayer** -> **Direct Connect / Add Server** -> enter `<HOST_ZEROTIER_IP>:25565`.
