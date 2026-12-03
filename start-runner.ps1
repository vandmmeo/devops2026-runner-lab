# Run from PowerShell with Docker Desktop using Linux containers.
$ErrorActionPreference = 'Stop'
$repo = 'https://github.com/vandmmeo/devops2026-runner-lab'
$name = 'devops2026-runner'
$image = 'ghcr.io/actions/actions-runner:latest'
$volume = 'devops2026-runner-home:/home/runner'
$socket = '/var/run/docker.sock:/var/run/docker.sock'

$os = docker info --format '{{.OSType}}'
if ($LASTEXITCODE -ne 0 -or $os -ne 'linux') { throw 'Start Docker Desktop in Linux containers mode.' }
$existing = docker ps -a --format '{{.Names}}'
if ($existing -contains $name) {
    docker start $name
    exit $LASTEXITCODE
}
$group = docker run --rm -v $socket alpine:3.16.2 stat -c '%g' /var/run/docker.sock
if ($LASTEXITCODE -ne 0) { throw 'Cannot read the Docker socket group.' }
Write-Host 'Open Settings > Actions > Runners > New self-hosted runner. Select Linux.'
Write-Host 'Paste the temporary registration token at the prompt. Input is hidden.'
$register = @'
set -eu
cd /home/runner
if [ ! -f .runner ]; then
  read -rsp "Registration token: " token
  echo
  ./config.sh --unattended --url "$1" --token "$token" --name devops2026-runner --labels devops2026,docker --work _work
fi
'@
docker run --rm -it -v $volume --entrypoint bash $image -c ($register.Replace([string][char]13,'')) bash $repo
if ($LASTEXITCODE -ne 0) { throw 'Registration failed.' }
docker run -d --name $name --restart unless-stopped --group-add $group -v $volume -v $socket --entrypoint /home/runner/run.sh $image
if ($LASTEXITCODE -ne 0) { throw 'Runner did not start.' }
docker logs --tail 20 $name
