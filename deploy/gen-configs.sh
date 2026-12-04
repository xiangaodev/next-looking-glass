#!/bin/bash
# 生成各节点 config.yaml。从 config.yaml 模板派生，按节点替换 server_location。
#
# 行为：
#   - 目标文件已存在时，保留其 ipv4 / listen / trust_proxy 等节点专属设置，
#     只更新 server_location 与 nodes 列表，避免覆盖成模板占位值。
#   - 目标文件不存在时，从 config.yaml 派生新建。
#   - nodes 顺序：两个 Proxy 节点排最前，其余按 TW -> HK 分组。

BASE=$(dirname "$0")/..
DEFAULT="$BASE/config.yaml"
CONFIG_DIR="$BASE/deploy/configs"

exec python3 - "$DEFAULT" "$CONFIG_DIR" <<'PY'
import sys, os, re

default, cfgdir = sys.argv[1], sys.argv[2]

# fqdn, server_location —— 顺序即导航栏显示顺序
NODES = [
    ("lg-tw-pxg.nimbus.com.tw",        "Proxy - Global"),
    ("lg-px-cd.nimbus.com.tw",         "Proxy - China Direct"),
    ("lg-tw-g.nimbus.com.tw",          "TW - Global"),
    ("lg-tw-cnd.nimbus.com.tw",        "TW - China Direct"),
    ("lg-tw-g-antiddos.nimbus.com.tw", "TW - Global AntiDDoS"),
    ("lg-hk-g.nimbus.com.tw",          "HK - Global"),
    ("lg-hk-cnd.nimbus.com.tw",        "HK - China Direct"),
    ("lg-hk-cndp.nimbus.com.tw",       "HK - China Direct Premium"),
]

width = max(len(n) for _, n in NODES) + 2
lines = ["nodes:"]
for fqdn, name in NODES:
    key = f'name: "{name}",'
    lines.append(f'  - {{ {key:<{width + 8}} url: "https://{fqdn}" }}')
BLOCK = "\n".join(lines)

os.makedirs(cfgdir, exist_ok=True)

for fqdn, name in NODES:
    target = os.path.join(cfgdir, f"{fqdn}.yaml")
    if os.path.exists(target):
        s = open(target).read()
        s = re.sub(r'^server_location:.*$', f'server_location: "{name}"', s, count=1, flags=re.M)
        s = re.sub(r'^nodes:\n(?:  - \{.*\n?)*', BLOCK + "\n", s, count=1, flags=re.M)
        open(target, "w").write(s)
        print(f"  {name} -> {os.path.basename(target)} (已存在，保留节点专属设置)")
    else:
        s = open(default).read()
        s = re.sub(r'^server_location:.*$', f'server_location: "{name}"', s, count=1, flags=re.M)
        s = re.sub(r'^nodes:\n(?:  - \{.*\n?)*', BLOCK + "\n", s, count=1, flags=re.M)
        open(target, "w").write(s)
        print(f"  {name} -> {os.path.basename(target)} (新建)")

print("Done")
print("提醒：新建节点需手动编辑 ipv4 / logo 等字段；已存在节点不会覆盖这些值。")
PY
