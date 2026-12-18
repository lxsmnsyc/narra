# http

## 0.2.2

### Patch changes

- Private modules and the package checks moved into nested folders (`check/main.nra` is the new check entry). Public module paths and behavior are unchanged.

## 0.2.1

### Patch changes

- The server rejects Transfer-Encoding on an HTTP/1.0 request with 400, and the client rejects a response that has Transfer-Encoding on HTTP/1.0 or both Transfer-Encoding and Content-Length, as RFC 9112 sections 6.1 and 6.3 require.

## 0.2.0

### Minor changes

- Remove `ClientOptions.maxBodyBytes`, `FormOptions` and `Forms.defaultOptions()`, and change `Forms.parts(request, options)` to `Forms.parts(request)`.
  The multipart parser now keeps fixed limits of 1000 parts and 16 KiB per part head, and the server's `maxBodyBytes` stays.
