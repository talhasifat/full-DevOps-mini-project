
**Total 6 CVE detected**

- CVE-2026-102276
- CVE-2026-102278
- CVE-2026-109383
- CVE-2026-109869
- CVE-2026-19534
- CVE-2026-87018


trivy identified vulnerabilites in packages that are not part of the applications refer to pipeline/workspace/txt file.
We'll have to modify the npm installer inside the Dockerfile, not the application package.json. Because the frontend runtime stage doesn't even copy node_modules or package.json—it only copies dist/ and docker-server.mjs. That means the vulnerable brace-expansion and undici reported by Trivy are not from the app's package.json, they are inside the global npm bundled in the node:24-alpine base image.
