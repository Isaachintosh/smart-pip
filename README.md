# smart-pip.sh
<h3>install requirements “line-by-line” without blocking</h3>

A shell script that scans all requirements.txt files under a root folder, installs what’s possible, and logs what fails with reasons and actionable hints. Perfect for large projects (e.g., Odoo addons) with many modules and legacy pins.

## What it does

Finds every requirements.txt starting at a root path.

Reads line by line and runs pip install per requirement (does not stop at first error).

## Produces:

installed.log → everything installed successfully.

broken-dependencies.log → failures with a reason and what to try next (e.g., missing OS libs).

Prerequisites

Python + pip on PATH (recommended: use a virtualenv/pyenv).

On Debian/Ubuntu/WSL, install base build tools:

    sudo apt update
    sudo apt install -y build-essential python3-dev pkg-config


(Optional) Common native deps for “tricky” packages:
#

## Install as needed:
    sudo apt install -y \
    libcairo2-dev libgirepository1.0-dev gir1.2-glib-2.0 \        # PyGObject / pycairo
    libldap2-dev libsasl2-dev \                                   # python-ldap
    libxml2-dev libxslt1-dev \                                    # lxml
    libpq-dev \                                                   # psycopg2
    libjpeg-dev zlib1g-dev libfreetype6-dev                       # Pillow
#
<h3>Installation</h3>

Save the script as smart-pip.sh somewhere in your repo and make it executable:

    chmod +x smart-pip.sh


Tip: version it under scripts/smart-pip.sh.

Basic usage
    
    ./smart-pip.sh /path/to/root


Example:

    ./smart-pip.sh /home/isaachintosh/tis/seguros


The script writes (to the current working directory):

<code>installed.log</code>

<code>broken-dependencies.log</code>

Passing extra pip options

Anything after the root path is forwarded to pip install:

    $ ./smart-pip.sh /home/isaachintosh/tis/seguros -q --no-cache-dir
    
    $ ./smart-pip.sh /home/isaachintosh/tis/seguros -i https://pypi.org/simple

#
<h3>Expected output</h3>

Live progress in the terminal (one pip install per requirement line).

A summary at the end with success/failure totals and log locations.

Understanding broken-dependencies.log

#
<h3>Each failure includes:</h3>

- FILE: 
    - which requirements.txt the line came from

- REQ:
    - the exact requirement line that failed

- REASON:
    - diagnosis + hint (what to install/change)

- pip error excerpt:
    - a short snippet for quick context

Typical reasons you’ll see:

<code>“Missing system headers/libs. Install: apt install -y libcairo2-dev pkg-config”</code>

<code>“No matching distribution on PyPI… Remove/adjust the version pin.”</code>

<code>“Incompatible with your Python version…”</code>

#
<h3>Customizing hints</h3>

The script contains a small rules → hints map for common packages.
To extend it, locate the declare -A HINTS block and add entries, e.g.:

<code>["\\bmy-package\\b"]="Install native deps: apt install -y libmine-dev"</code>


Use simple regex (quoted). \\b helps match only the package name.

#

<h3>Best practices</h3>

Run inside a virtualenv:

    $ pyenv virtualenv 3.12.6 odoo-16
    
    $ pyenv activate odoo-16
    
    $ ./smart-pip.sh /my/project


If many packages <code>“don’t exist on PyPI”</code>, they might actually be OS packages (install with apt) or stale pins.

If you see <code>“Dependency … not found / fatal error: …”</code>, you’re missing native headers/libs (check the hint in the log).

#

<h3>Quick troubleshooting</h3>

PyPI timeouts / network issues
Retry with <code>--no-cache-dir</code> or use a mirror:

    $ ./smart-pip.sh /root -i https://pypi.org/simple --timeout 120


Version resolution conflicts (ResolutionImpossible)
Relax/review pins or align versions across modules.

WSL
Install native packages with apt inside the Linux distro, not Windows.
If behind a corporate proxy, export HTTP_PROXY/HTTPS_PROXY.

#

<h3>End-to-end example (Odoo addons)</h3>

    $ pyenv virtualenv 3.12.6 odoo-16
    
    $ pyenv activate odoo-16

Common native build deps

    $ sudo apt update
    $ sudo apt install -y build-essential python3-dev pkg-config \
    libcairo2-dev libgirepository1.0-dev gir1.2-glib-2.0 \
    libldap2-dev libsasl2-dev libxml2-dev libxslt1-dev libpq-dev \
    libjpeg-dev zlib1g-dev libfreetype6-dev

#

<h3>Run the script<h3>

    $ ./smart-pip.sh /home/isaachintosh/tis/seguros -q

# 
<h3>License</h3>

Free to use and adapt. If you improve the hints, share them back so we can level up the script together 🚀