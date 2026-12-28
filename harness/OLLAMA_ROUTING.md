# Ollama cross-device routing and model selection

Verified so far:

- Ollama 0.40.26 is installed locally.
- `llama3.1:latest` is installed and can answer through a desktop request.
- An SSH tunnel to desktop Ollama successfully produced `TUNNEL_OK` through the laptop.
- Desktop GPU inventory reports NVIDIA GeForce RTX 2060 with 6144 MiB (6 GB) total memory.
- Ollama reports the current `llama3.1:latest` run as 25% GPU / 75% CPU for 4096 context.

The tunnel result is verified. Desktop GPU utilization and laptop production routing should still be
measured per model/session.

## Model decision

For this GPU, evaluate Qwen2.5-Coder 7B before assuming it is better:

- Qwen2.5-Coder 7B is usually a stronger coding-oriented candidate than a general 8B instruct model.
- Its common Ollama 4-bit build is comparable in size to `llama3.1:latest` and may fit in 6 GB,
  but 6 GB is not large enough to assume comfortable GPU-only operation.
- Start with 2048 or 4096 context. 8192 can reduce GPU headroom and trigger CPU offload.
- If Ollama reports CPU/GPU split, use that result to decide whether the model is acceptable;
  a split model can work but is often slower than full GPU execution.

Recommended test order:

1. `qwen2.5-coder:3b` as a 6 GB-GPU-friendly coding baseline.
2. `qwen2.5-coder:7b` with 2048 context.
3. `qwen2.5-coder:7b` with 4096 context only if 2048 fits comfortably.
4. Keep `llama3.1:latest` as the general-purpose fallback.

Do not infer coding quality from VRAM alone. Compare identical coding prompts, edit success,
syntax/test pass rate, hallucination rate, latency, and GPU/CPU split.

## Desktop install and test

Use the absolute executable until PATH is repaired:

```powershell
$ollama = "$env:LOCALAPPDATA\Programs\Ollama\ollama.exe"

& $ollama pull qwen2.5-coder:3b
& $ollama pull qwen2.5-coder:7b
& $ollama list
& $ollama ps
```

Run a 2048-context 7B smoke test:

```powershell
& $ollama run qwen2.5-coder:7b `
  "Write a Python function that returns the nth Fibonacci number. Include only code."
```

Compare model/runtime state in another terminal:

```powershell
nvidia-smi
& "$env:LOCALAPPDATA\Programs\Ollama\ollama.exe" ps
```

## API smoke test with bounded context

PowerShell 5.1:

```powershell
$body = @{
  model = "qwen2.5-coder:7b"
  prompt = "Write a Python function to parse JSON and return the 'name' field."
  stream = $false
  options = @{
    num_ctx = 2048
  }
} | ConvertTo-Json -Depth 5

Invoke-RestMethod `
  -Uri "http://127.0.0.1:11434/api/generate" `
  -Method Post `
  -ContentType "application/json" `
  -Body $body
```

## Laptop tunnel test

Laptop, using 11435 if 11434 is occupied:

```powershell
ssh -N -L 11435:127.0.0.1:11434 JWRup@<desktop-tailscale-ip>
```

Second laptop terminal:

```powershell
Invoke-RestMethod -Uri "http://127.0.0.1:11435/api/tags"
```

Generate through the tunnel:

```powershell
$body = @{
  model = "qwen2.5-coder:7b"
  prompt = "Reply exactly: QWEN_TUNNEL_OK"
  stream = $false
  options = @{ num_ctx = 2048 }
} | ConvertTo-Json -Depth 5

Invoke-RestMethod `
  -Uri "http://127.0.0.1:11435/api/generate" `
  -Method Post `
  -ContentType "application/json" `
  -Body $body
```

## Evaluation rubric

Compare:

- identical coding prompts;
- syntax/test pass rate;
- tool/API edit success;
- hallucinated APIs/files;
- latency;
- GPU memory peak;
- Ollama processor split;
- 2048 versus 4096 context behavior;
- laptop tunnel reliability.

Pass criteria for a 7B recommendation:

- 7B completes the coding smoke prompts;
- no crash/out-of-memory/offload behavior makes latency unacceptable;
- coding eval passes exceed or improve on the selected smaller/general fallback;
- laptop tunnel remains stable.
