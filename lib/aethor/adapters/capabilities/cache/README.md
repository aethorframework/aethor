# Cache adapters

One adapter per tool that serves the `cache` capability; `redis.rb` is the default. Each stands for a
module of `modules/` and answers the `Capabilities::Service` contract (see `../README.md`).

- **Goes here:** what only the cache tool knows (its module name, port, credentials).
- **Not here:** how apps reach the cache in Compose (`pipeline/rendering/`).
