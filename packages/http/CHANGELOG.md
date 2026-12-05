# http

## 0.2.0

### Minor changes

- Remove `ClientOptions.maxBodyBytes`, `FormOptions` and `Forms.defaultOptions()`, and change `Forms.parts(request, options)` to `Forms.parts(request)`.
  The multipart parser now keeps fixed limits of 1000 parts and 16 KiB per part head, and the server's `maxBodyBytes` stays.
