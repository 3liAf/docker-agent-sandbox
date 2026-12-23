# docker-agent-sandbox

A small Alpine container for running untrusted, LLM-generated Python and Node.js scripts, with a script that checks the isolation is really switched on.

## Usage

```bash
docker build -t docker-agent-sandbox .

docker run --rm -it \
  --network none \
  --read-only \
  --tmpfs /sandbox:rw,nosuid,nodev,size=64m,uid=1000,gid=1000,mode=0700 \
  --tmpfs /tmp:rw,nosuid,nodev,size=64m \
  --cap-drop ALL \
  --security-opt no-new-privileges \
  --pids-limit 128 \
  --memory 512m --memory-swap 512m \
  --cpus 1.0 \
  docker-agent-sandbox
```

The flags matter. A plain `docker run docker-agent-sandbox` gives you a non-root user and Docker's defaults, including network access.

## Check the isolation

Run `sandbox-check` in place of `bash`, with the same flags. It inspects the container from the inside and exits 1 if anything is missing.

## What each part does

| Protection | Set by |
|---|---|
| Non-root user (`sandboxuser`, UID 1000) | Image |
| Zombie process reaping (`tini`) | Image |
| Syscall filter | Docker's default seccomp profile |
| No network | `--network none` |
| Read-only root, writable only in `/sandbox` and `/tmp` | `--read-only`, `--tmpfs` |
| No Linux capabilities | `--cap-drop ALL` |
| No privilege gain through setuid binaries | `--security-opt no-new-privileges` |
| Fork bomb, memory and CPU limits | `--pids-limit`, `--memory`, `--memory-swap`, `--cpus` |

## Limits

- Containers share the host kernel, so a kernel exploit can escape. For hostile or multi-tenant workloads, use gVisor or a microVM such as Firecracker.
- There is no time limit. Wrap the command in `timeout` or stop the container from outside.
- `/sandbox` is held in memory and is lost when the container exits.
- The limit checks in `sandbox-check` need cgroup v2.

## License

MIT License. See [LICENSE](LICENSE) for details.
