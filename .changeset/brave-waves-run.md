---
"http": patch
---

The server rejects Transfer-Encoding on an HTTP/1.0 request with 400, and the client rejects a response that has Transfer-Encoding on HTTP/1.0 or both Transfer-Encoding and Content-Length, as RFC 9112 sections 6.1 and 6.3 require.
