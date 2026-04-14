# Burp Firefox Launcher

![Platform](https://img.shields.io/badge/platform-linux-blue)
![Tested](https://img.shields.io/badge/tested-Kali%20Linux-green)
![License](https://img.shields.io/badge/license-MIT-lightgrey)

### Test it on Kali Linux only

A fully automated launcher that configures Firefox to work with Burp
Suite.

## Features

-   Dedicated Firefox profile (`burp-profile`)
-   Automatic proxy configuration (`127.0.0.1:8080`)
-   Auto-download of Burp CA certificate
-   Automatic certificate import (NSS)
-   One-command launch
-   Fully isolated from your normal browsing environment

## Requirements

-   Linux (tested on Kali)
-   Firefox installed
-   Burp Suite running on `127.0.0.1:8080`
-   curl
-   libnss3-tools (auto-installed if missing)

## Installation

``` bash
chmod +x burp-firefox.sh
```

## Usage

Start Burp Suite:

``` bash
burpsuite
```

Run the launcher:

``` bash
./burp-firefox.sh
```

## How It Works

1.  Creates a Firefox profile (`burp-profile`) if it does not exist\
2.  Writes proxy configuration using `user.js`\
3.  Checks for `cacert.der` in the script directory\
4.  Downloads the certificate from Burp if missing\
5.  Imports the certificate into Firefox's NSS database\
6.  Launches Firefox ready for interception

## Troubleshooting

### Certificate issues

``` bash
sudo apt install libnss3-tools
```

### Proxy not intercepting

Ensure Burp is running on: 127.0.0.1:8080

### Reset profile

``` bash
rm -rf ~/.mozilla/firefox/*burp-profile*
```

## Security Notice

This setup installs a trusted Certificate Authority in Firefox. Use only
for testing.

## License

MIT License
