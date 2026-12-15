# IoT

Scripts to run the outer VM (Debian 13) with QEMU, without root.

## Usage

Run `make init` the first time, then `make up` and `make down` day to day.

| Command | What it does |
|---|---|
| `make init` | Checks the computer, downloads the base image, creates the VM, boots it and provisions it |
| `make up` | Boots a VM already created with `make init` and waits until SSH answers |
| `make provision` | Runs the Ansible playbook in the running VM. `make init` does it once; run it again after changing `ansible/` or if provisioning failed |
| `make check` | Only checks that the computer can run the VM |
| `make ssh` | Connects to the running VM |
| `make down` | Shuts the VM down, keeping its disk |
| `make reset` | Deletes the VM (asks first), keeping the downloaded image |

After booting, the VM may take a moment before it accepts SSH connections.

## Data path

By default the VM files go in `~/goinfre/inception-of-things`, meant for the campus PCs.
goinfre is local to each PC, so run `make init` again on a different one.

On your own Linux machine, change the path in `config.env`:

```sh
cp config.example.env config.env
# then uncomment and edit:
DATA_DIR=~/path/of/your/choice
```
