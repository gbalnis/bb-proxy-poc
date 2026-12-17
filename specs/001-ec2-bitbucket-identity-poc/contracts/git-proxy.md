# Git/Proxy Interface Contract

## Git Workload to NGINX Proxy

- **Transport**: HTTPS with server-certificate validation by the Git client and mandatory client-certificate verification by NGINX (mTLS).
- **Client identity**: A POC-only X.509 client certificate issued by the test CA. The client private key is distinct from the Bitbucket token and remains on the Git workload for this experiment.
- **Operations**: Git CLI clone and fetch only, against the approved non-production repository through the proxy URL.
- **Client Authorization header**: The Git workload does not send the Bitbucket token. Any client-supplied `Authorization` value MUST be replaced or rejected, never forwarded as the upstream token.
- **Untrusted identity**: A missing, invalid, expired, or revoked client certificate is rejected before the request is forwarded to Bitbucket Data Center.
- **Response**: Return the Git operation result; the upstream Bitbucket token MUST NOT appear in response headers or body.

## NGINX Proxy to Bitbucket Data Center

- **Transport**: HTTPS with upstream server certificate verification enabled.
- **Target**: One explicitly approved non-production project/repository path. The proxy MUST NOT provide arbitrary upstream proxying.
- **Authentication**: The proxy sends the repository-scoped HTTP access token as a Bearer authorization header on upstream requests. This token is retrieved only by the proxy's instance role.
- **Authorization**: The token has repository-read permission; the POC allows clone/fetch only. Git request method alone is not an authorization policy.
- **Header/log handling**: The injected Authorization value is upstream-only and MUST NOT be included in access/error logs, client responses, diagnostic output, or Terraform outputs.
- **Redirect handling**: Upstream 3xx responses are rejected with a denial response; they MUST NOT redirect the Git client around the authenticated proxy. Redirect compatibility is not validated by this POC.
- **Failure behavior**: Invalid client identity, out-of-scope repository, missing token, or upstream authentication failure results in denied/failed Git access. Do not retry or redirect the secret to another host.

## POC Boundary

This contract is for one workload, one proxy, and one repository. Push, Git LFS, submodules, redirects, arbitrary repository routing, production use, load, and resilience are not validated.