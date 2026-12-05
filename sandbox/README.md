# Sandbox setup

## Install

```sh
brew trust docker/tap
brew install docker/tap/sbx
```

## Login

Login is required but it doesn't really matter.

```sh
sbx login
```

"The sbx CLI and local sandbox compute are free to use, including for commercial and professional work."

https://docs.docker.com/ai/sandboxes/faq/#is-docker-sandboxes-free-can-i-use-it-commercially

https://docs.docker.com/ai/sandboxes/faq/#why-do-i-need-to-sign-in

## Common settings

```sh
sbx settings set clipboard.imagePaste true
sbx settings set clipboard.textCopy true
```

You need a terminal that supports **OSC 52** to copy text from the agent to clipboard, i.e. Ghostty, iTerm2.

## GitHub

Store a GitHub token globally (available to all sandboxes)

```sh
sbx secret set github
# or
sbx secret set github --command 'gh auth token'
```

Or add this to your `sbxenv.local.yaml`

```sh
secrets:
  github:
    command: 'gh auth token'
```

> [!WARNING]
> Do not authenticate inside the sandbox, it defeats the whole purpose.

## Set network policy

I recommend allowing all:

```sh
sbx policy init allow-all
```

## Import host's agents config

To automatically copy skills, commands, AGENTS.md from your machine into the sandbox:

```sh
export SBX_COPY_HOST_AGENT_CONFIG=true
```

Feel free to open a PR to add support for more agents in `./sandbox/scripts`.

If you just want to copy skills, you can run sbx's built-in command directly.

```sh
sbx skills import
```

## Run the agent

From the repo root:

```sh
./sbxrun.sh <agent> [sandbox name]
```

The `[sandbox name]` is optional, it defaults to `calendr-<agent>`.

The script creates the sandbox, attaches to it and launches the agent.

It imports skills, commands, load mcp tools, so it can take a few seconds to finish the setup.

I recommend attaching to the sandbox manually after the first run, if everything loaded properly.

```sh
sbx exec -it <sandbox name> <agent>
```

You can check your sandboxes and their statuses with:

```sh
sbx ls
```

Stop them to free resources:

```sh
sbx stop <sandbox name>
# or
sbx daemon stop
```

## Attach a shell

If you need to inspect the sandbox.

```sh
sbx exec -it <sandbox name> bash
```

## Git

To support repos cloned via SSH, you have to add your ssh key to the ssh-agent on the host

```sh
ssh-add ~/.ssh/id_ed25519
```

SSH agent forwarding is enabled by default.

## 1Password SSH agent

Create an agent.sock link
```sh
mkdir ~/.1password
ln -sf "$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock" ~/.1password/agent.sock
```

Point the sandbox to 1P's ssh-agent
```sh
sbx settings set ssh.agentSocketPath "$HOME/.1password/agent.sock"
```

(Optional) If you need a more granular config of your keys
you can add a post create hook to your `sbxenv.local.yaml`.

Note that 1P uses the public key for the mapping,
so the sandbox still can't see your private keys.

### Example

```yaml
lifecycle:
  postCreate:
    - name: Copy SSH config and public keys
      command: |
        SBX_SANDBOX_NAME="${{ env.args.name }}"
        sbx cp ~/Projects/sbx-ssh/config "$SBX_SANDBOX_NAME:/home/agent/.ssh/"
        sbx cp ~/Projects/sbx-ssh/id_ed25519.pub "$SBX_SANDBOX_NAME:/home/agent/.ssh/"
        sbx exec --user 0 "$SBX_SANDBOX_NAME" chown -R agent:agent /home/agent/.ssh
```

## Delete sandbox

```sh
sbx rm <sandbox name> --force
```

## MCP services

This repository uses the default mcp gateway from sbx because we basically only need xcode's mcpbridge for this project.

The default bridge is quite limited though. It didn't even support namespaces until very recently.

This has been addressed with the `mcp.useServerNamePrefixes` setting, but for some reason it is disabled by default.

```sh
sbx settings set mcp.useServerNamePrefixes true
```

If you need a more advanced setup I recommend [FastMCP](https://github.com/PrefectHQ/fastmcp).

You can use namespaces, change client metadata, even build your own OAuth adapter.

You can then use it like this:

```yaml
mcp:
  servers:
    - name: ${{ env.args.name }}-services
      command: uv
      args: [run, --script, '${{ env.fileDir }}/sandbox/mcp/services-mcp.py']
```

I won't commit the python code here, but your agent can easily figure it out. 😉

## Documentation

- [Install Docker Sandboxes](https://docs.docker.com/ai/sandboxes/install/)
- [Specs for sbxenv.yaml](https://docs.docker.com/ai/sandboxes/configuration/environment-files)
