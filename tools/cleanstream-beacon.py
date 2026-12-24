#!/usr/bin/env python3
"""CleanStream finder.

Run this script on the OBS computer. It tells CleanStream on the iPhone
where this computer is on the local network. The app can then fill the
OBS listener address without typing the computer's IP address.

Pure Python standard library. No packages to install.
Stop it with Ctrl+C when the match is over.
"""

import argparse
import socket
import struct
import sys
import time

SERVICE = "_cleanstream._udp.local"
ENUM_SERVICE = "_services._dns-sd._udp.local"
MULTICAST_GROUP = "224.0.0.251"
MDNS_PORT = 5353


def encode_name(name):
    out = b""
    for label in name.strip(".").split("."):
        data = label.encode("utf-8")[:63]
        if not data:
            continue
        out += bytes([len(data)]) + data
    return out + b"\x00"


def read_name(data, offset):
    labels = []
    jumped = False
    end_offset = offset
    seen = set()
    while offset < len(data):
        length = data[offset]
        if length == 0:
            offset += 1
            if not jumped:
                end_offset = offset
            break
        if length & 0xC0 == 0xC0:
            if offset + 1 >= len(data):
                break
            pointer = ((length & 0x3F) << 8) | data[offset + 1]
            if not jumped:
                end_offset = offset + 2
                jumped = True
            if pointer in seen:
                break
            seen.add(pointer)
            offset = pointer
            continue
        offset += 1
        labels.append(data[offset:offset + length].decode("utf-8", "replace"))
        offset += length
    return ".".join(labels), end_offset


def make_record(name, record_type, rdata, ttl=120, cache_flush=False):
    record_class = 0x8001 if cache_flush else 0x0001
    return (
        encode_name(name)
        + struct.pack("!HHIH", record_type, record_class, ttl, len(rdata))
        + rdata
    )


def txt_record(ip, port):
    entries = ["ip=" + ip, "port=" + str(port), "app=CleanStream"]
    rdata = b""
    for entry in entries:
        raw = entry.encode("utf-8")
        rdata += bytes([len(raw)]) + raw
    return rdata


def build_records(instance_name, host_name, ip, port):
    instance_full = instance_name + "." + SERVICE
    host_full = host_name + ".local"
    return [
        make_record(SERVICE, 12, encode_name(instance_full)),
        make_record(
            instance_full,
            33,
            struct.pack("!HHH", 0, 0, port) + encode_name(host_full),
            cache_flush=True,
        ),
        make_record(instance_full, 16, txt_record(ip, port), cache_flush=True),
        make_record(host_full, 1, socket.inet_aton(ip), cache_flush=True),
        make_record(ENUM_SERVICE, 12, encode_name(SERVICE)),
    ]


def build_packet(records, question=None):
    if question is None:
        header = struct.pack("!HHHHHH", 0, 0x8400, 0, len(records), 0, 0)
        return header + b"".join(records)
    header = struct.pack("!HHHHHH", 0, 0x8400, 1, len(records), 0, 0)
    return header + question + b"".join(records)


def parse_question(data):
    if len(data) < 12:
        return None
    _, flags, qdcount, _, _, _ = struct.unpack("!HHHHHH", data[:12])
    if flags & 0x8000 or qdcount < 1:
        return None
    name, offset = read_name(data, 12)
    if offset + 4 > len(data):
        return None
    qtype, qclass = struct.unpack("!HH", data[offset:offset + 4])
    question = data[12:offset + 4]
    return name.lower(), qtype, qclass, question


def local_ip(preferred):
    if preferred:
        return preferred
    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
    try:
        sock.connect(("8.8.8.8", 80))
        return sock.getsockname()[0]
    except OSError:
        pass
    finally:
        sock.close()
    try:
        return socket.gethostbyname(socket.gethostname())
    except OSError:
        return "127.0.0.1"


def main():
    parser = argparse.ArgumentParser(description="Tell CleanStream where this OBS computer is.")
    parser.add_argument("--ip", help="IPv4 address of this computer on the phone's network.")
    parser.add_argument("--port", type=int, default=9000, help="OBS SRT listener UDP port. Default: 9000.")
    parser.add_argument("--name", help="Name shown in the CleanStream app.")
    args = parser.parse_args()

    ip = local_ip(args.ip)
    port = args.port
    if not (1 <= port <= 65535):
        print("The port must be from 1 to 65535.", file=sys.stderr)
        return 1
    hostname = socket.gethostname().split(".")[0][:32] or "computer"
    instance = (args.name or ("CleanStream on " + hostname))[:63]
    host_name = "cleanstream-" + "".join(ch if ch.isalnum() or ch == "-" else "-" for ch in hostname.lower())[:40]
    instance_full = instance + "." + SERVICE

    sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM, socket.IPPROTO_UDP)
    sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    if hasattr(socket, "SO_REUSEPORT"):
        try:
            sock.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEPORT, 1)
        except OSError:
            pass
    sock.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_TTL, 255)
    sock.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_LOOP, 1)
    try:
        sock.setsockopt(socket.IPPROTO_IP, socket.IP_MULTICAST_IF, socket.inet_aton(ip))
    except OSError:
        pass

    bound = False
    try:
        sock.bind(("", MDNS_PORT))
        membership = socket.inet_aton(MULTICAST_GROUP) + socket.inet_aton(ip)
        try:
            sock.setsockopt(socket.IPPROTO_IP, socket.IP_ADD_MEMBERSHIP, membership)
        except OSError:
            sock.setsockopt(
                socket.IPPROTO_IP,
                socket.IP_ADD_MEMBERSHIP,
                socket.inet_aton(MULTICAST_GROUP) + socket.inet_aton("0.0.0.0"),
            )
        bound = True
    except OSError:
        bound = False

    records = build_records(instance, host_name, ip, port)
    announce = build_packet(records)

    print("CleanStream finder is running.")
    print("Computer: " + instance)
    print("Address:  " + ip + " (OBS UDP port " + str(port) + ")")
    print("On the iPhone, tap Find OBS computer in CleanStream.")
    print("Allow UDP port " + str(MDNS_PORT) + " through the firewall if asked.")
    print("Keep this window open. Press Ctrl+C to stop.")

    try:
        if bound:
            sock.settimeout(0.5)
        else:
            sock.settimeout(0)
        last_announce = 0.0
        while True:
            now = time.monotonic()
            if now - last_announce >= 2.0:
                sock.sendto(announce, (MULTICAST_GROUP, MDNS_PORT))
                last_announce = now

            if not bound:
                time.sleep(0.5)
                continue

            try:
                data, address = sock.recvfrom(9000)
            except socket.timeout:
                continue
            except OSError:
                time.sleep(0.2)
                continue

            parsed = parse_question(data)
            if parsed is None:
                continue
            qname, qtype, qclass, question = parsed
            if qclass not in (1, 255) and qclass != 0x8001:
                continue
            wanted = (
                qname in (
                    SERVICE,
                    instance_full.lower(),
                    host_name.lower() + ".local",
                    ENUM_SERVICE,
                )
                or qtype == 255
            )
            if not wanted:
                continue
            reply = build_packet(records, question)
            try:
                sock.sendto(reply, (MULTICAST_GROUP, MDNS_PORT))
                sock.sendto(reply, address)
            except OSError:
                pass
    except KeyboardInterrupt:
        print("\nCleanStream finder stopped.")
    finally:
        sock.close()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
