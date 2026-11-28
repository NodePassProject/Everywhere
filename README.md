<div align="center">

<div>
    <a href="https://apps.apple.com/app/id6766003090">
        <img width="100" height="100" alt="Everywhere" src="https://storage.everywhere-proxy.com/Everywhere-AppIcon.png" />
    </a>
</div>

# Everywhere

**One app. Three networking engines. Your rules.**

Everywhere is a powerful proxy and tunneling app for iOS that puts you in
charge of how your device talks to the internet. Bring your own
configuration, pick the engine you trust, and flip a switch. That's it.

<div>
    <a href="https://apps.apple.com/app/id6766003090">
        <img width="128" src="https://storage.everywhere-proxy.com/Download%20on%20the%20App%20Store.png" />
    </a>
</div>

</div>

---

## Why Everywhere?

Most networking apps lock you into a single backend and a single way of
doing things. Everywhere doesn't. It bundles three of the most popular
open-source proxy cores in one place, gives them a clean home, and lets
you move between them whenever you like.

## Supported Protocols

| Protocol         | Xray-core    | sing-box     | mihomo       | Everywhere   |
|------------------|--------------|--------------|--------------|--------------|
| VLESS            | [✓](https://core-tutorial.everywhere-proxy.com/xray/vless) | [✓](https://core-tutorial.everywhere-proxy.com/singbox/vless) | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/vless) | ✓ |
| VMess            | [✓](https://core-tutorial.everywhere-proxy.com/xray/vmess) | [✓](https://core-tutorial.everywhere-proxy.com/singbox/vmess) | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/vmess) | ✓ |
| Trojan           | [✓](https://core-tutorial.everywhere-proxy.com/xray/trojan) | [✓](https://core-tutorial.everywhere-proxy.com/singbox/trojan) | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/trojan) | ✓ |
| Shadowsocks      | [✓](https://core-tutorial.everywhere-proxy.com/xray/shadowsocks) | [✓](https://core-tutorial.everywhere-proxy.com/singbox/shadowsocks) | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/shadowsocks) | ✓ |
| ShadowsocksR     | — | [✓](https://core-tutorial.everywhere-proxy.com/singbox/ssr) | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/ssr) | ✓ |
| Hysteria2        | [✓](https://core-tutorial.everywhere-proxy.com/xray/hysteria2) | [✓](https://core-tutorial.everywhere-proxy.com/singbox/hysteria2) | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/hysteria2) | ✓ |
| WireGuard        | [✓](https://core-tutorial.everywhere-proxy.com/xray/wireguard) | [✓](https://core-tutorial.everywhere-proxy.com/singbox/wireguard) | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/wireguard) | ✓ |
| Naive            | — | [✓](https://core-tutorial.everywhere-proxy.com/singbox/naive) | — | — |
| TUIC             | — | [✓](https://core-tutorial.everywhere-proxy.com/singbox/tuic) (v5) | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/tuic) (v4 + v5) | ✓ (v4 + v5) |
| AnyTLS           | — | [✓](https://core-tutorial.everywhere-proxy.com/singbox/anytls) | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/anytls) | ✓ |
| Sudoku           | — | — | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/sudoku) | ✓ |
| Tor              | — | [✓](https://core-tutorial.everywhere-proxy.com/singbox/tor) | — | ✓ |
| SSH              | — | [✓](https://core-tutorial.everywhere-proxy.com/singbox/ssh) | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/ssh) | ✓ |
| SOCKS            | [✓](https://core-tutorial.everywhere-proxy.com/xray/http-socks) | [✓](https://core-tutorial.everywhere-proxy.com/singbox/http-socks) | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/http-socks) | ✓ |
| HTTP             | [✓](https://core-tutorial.everywhere-proxy.com/xray/http-socks) | [✓](https://core-tutorial.everywhere-proxy.com/singbox/http-socks) | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/http-socks) | ✓ |
| Tailscale        | — | [✓](https://core-tutorial.everywhere-proxy.com/singbox/tailscale) | [✓](https://core-tutorial.everywhere-proxy.com/mihomo/tailscale) | ✓ |

## Supported Cores

| Core      | Config    | Supported? |
|-----------|-----------|------------|
| Xray-core | JSON      | ✓          |
| sing-box  | JSON      | ✓          |
| mihomo    | YAML      | ✓          |

## Features

- **Maximum flexibility** - Switch cores whenever you want. Three
  engines live side by side in the same app, one tap apart.
- **Universal experience** - Same UI, same editor, same dashboard
  wiring no matter which core you picked. Switching engines doesn't
  mean relearning the app.
- **Low overhead** - Only one core runs at a time, talking directly
  to the iOS `utun` device. No userspace `tun→socks` bridge, no
  extra hops, no idle daemons in the background.
- **BYOC (Bring Your Own Config)** - Paste a URL, import a file, or
  type one in. Whatever config you already have, it just works — no
  conversion, no lock-in.
- **Configuration as craft** - Your config decides how your phone
  meets the internet. The editor inside Everywhere gives it the
  treatment it deserves, so writing it feels less like filling a
  form and more like making something.
- **Total transparency** - Nothing about the tunnel is hidden from
  you. Every byte, every connection, every routing decision shows
  up the moment it happens, right inside the app.
- **One native dashboard** - Nodes, traffic, connections, rules and
  logs in the same SwiftUI screens for all three cores. What a core
  can't do is labelled, not hidden — see the table below.
- **Engineered isolation** - Three engines in one app, never in
  each other's way. Each lives in its own world, with its own
  files, its own state, its own rules.

## Dashboard

The dashboard that appears while the tunnel is running is the same for
every core. mihomo and sing-box are driven through their clash API on
loopback; Xray-core has no such API, so EverywhereCore serves the same
data in-process.

| Feature                          | Xray-core | sing-box | mihomo |
|----------------------------------|-----------|----------|--------|
| Switch node                      | ✓ (balancers) | ✓ (selectors) | ✓ |
| Pin a node in an automatic group | ✓ | — | ✓ |
| Latency test                     | ✓ | ✓ | ✓ |
| Live speed and totals            | ✓ | ✓ | ✓ |
| Rules                            | ✓ | ✓ | ✓ |
| Logs                             | ✓ | ✓ | ✓ |
| Connections (list, close)        | — | ✓ | ✓ |
| Outbound mode                    | — | ✓ | ✓ |
| DNS query, flush DNS / fake-IP   | — | ✓ | ✓ |
| Proxy and rule providers         | — | — | ✓ |
| Update GEO databases             | — | — | ✓ |
| Per-outbound traffic totals      | ✓ | — | — |

Xray switches nodes through `routing.balancers`: a balancer shows up as
a group, and choosing one of its outbounds pins the balancer to it. A
configuration without balancers still lists every outbound for latency
tests and traffic totals.

## Getting Started

### Build from Source

```bash
git clone https://github.com/NodePassProject/Everywhere.git
cd Everywhere
./build.sh
open Everywhere.xcodeproj
```

`build.sh` wires the `EverywhereCore` SwiftPM dependency + Runestone
into the Xcode project. The Go cores themselves are downloaded as a
prebuilt xcframework by SwiftPM on first resolve, and the dashboard is
native SwiftUI — no Node, no pnpm, no Vite step. Plug in your signing
identity and run on a device or the simulator.

To run an `xcodebuild` simulator smoke test as the final step:

```bash
./build.sh --build-app
```

## Acknowledgements

Everywhere stands on the shoulders of the projects that do the real
networking work:

- [Xray-core](https://github.com/XTLS/Xray-core)
- [sing-box](https://github.com/SagerNet/sing-box)
- [mihomo](https://github.com/MetaCubeX/mihomo)
- [Runestone](https://github.com/simonbs/Runestone)

Huge thanks to everyone who maintains them.

## Related Projects

<table>
<tr>
<td width="100" valign="middle">
<a href="https://apps.apple.com/us/app/id6758235178"><img width="80" height="80" alt="Anywhere" src="https://storage.everywhere-proxy.com/Anywhere-AppIcon.png" /></a>
</td>
<td valign="middle">
<a href="https://github.com/NodePassProject/Anywhere"><b>Anywhere</b></a><br>
<sub>The best native proxy client for iOS, iPadOS, and tvOS.</sub>
</td>
</tr>
</table>

## License

Everywhere is licensed under the [GNU General Public License v3.0](LICENSE).

Copyright © 2026 NodePassProject.

If you ship a modification, ship the source too. That's the deal.

---

If Everywhere makes your phone's network behave the way you want, give
the repo a star — it helps others find it.
