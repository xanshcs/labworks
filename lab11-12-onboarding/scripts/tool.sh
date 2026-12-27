#!/usr/bin/env bash
set -euo pipefail
trap 'echo "tool.sh: error on line $LINENO" >&2' ERR

usage() { echo "Usage: tool.sh disk|users|check USER|newuser USER"; }
disk() { df -h; }
users() { who; }
check() { id "$user" || exit 1; }

newuser() {
    if [[ "$EUID" -ne 0 ]]; then
        echo "Run with sudo" >&2
        exit 1
    fi
    if id "$user" &>/dev/null; then
        echo "User already exists"
        exit 3
    fi
    groupadd -f staff
    useradd -m -U -G staff -s /bin/bash "$user"
    chmod 750 "/home/$user"
    passwd "$user"
    chage -d 0 "$user"
    echo "User created successfully"
}

a="${1:-}"
user="${2:-}"

if [[ $# -eq 0 ]]; then
    echo "1. Disk"
    echo "2. Users"
    echo "3. Check"
    echo "4. NewUser"
    read -r -p "Select: " a
    if [[ "$a" == 3 || "$a" == 4 ]]; then
        read -r -p "Username: " user
    fi
fi

if [[ "$a" =~ ^(3|4|check|newuser)$ ]]; then
    if [[ ! "$user" =~ ^[a-z][a-z0-9]{2,15}$ ]]; then
        echo "Invalid or missing username" >&2
        exit 2
    fi
    [[ $# -le 2 ]] || { usage; exit 2; }
else
    [[ $# -le 1 ]] || { usage; exit 2; }
fi

case "$a" in
1|disk) disk ;;
2|users) users ;;
3|check) check ;;
4|newuser) newuser ;;
-h|--help) usage ;;
*) usage; exit 2 ;;
esac
