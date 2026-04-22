# mydnschecker

A lightweight Bash tool that queries a domain across multiple public DNS resolvers and displays the results in a structured table for quick comparison.

## Purpose

`mydnschecker` helps you:

- Compare DNS responses across multiple resolvers
- Identify inconsistencies in DNS resolution
- Troubleshoot DNS changes and caching behavior
- Perform fast, repeatable DNS checks directly from the terminal

## Requirements

- `bash`
- `dig` (part of BIND utilities)

### Install `dig` (if needed)

macOS:
brew install bind

Linux (Debian/Ubuntu):
sudo apt install dnsutils

Optional (for timeout support on macOS):
brew install coreutils

## Usage

./mydnschecker.sh <domain> [record_type]

### Examples

./mydnschecker.sh example.com
./mydnschecker.sh example.com A
./mydnschecker.sh example.com AAAA
./mydnschecker.sh example.com MX
./mydnschecker.sh example.com TXT

### List configured resolvers

./mydnschecker.sh --list

### Show help

./mydnschecker.sh --help

## Output Format

Resolver | IP | Region | Answer

## Interpretation Guide

- Matching answers: consistent resolution
- Different answers: caching, geo-routing, or DNS changes
- NOANSWER: no record returned
- TIMEOUT/ERROR: resolver unreachable

## How It Works

Uses dig against multiple resolvers and prints results in a table.

## Limitations

- Resolver regions are approximate
- Uses sampled resolvers, not full global coverage
- No TTL or DNSSEC visibility

## License

Free to use and modify
