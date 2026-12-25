# Contributing

Thanks for helping. One person looks after Zonewright in their spare time, so an answer may take a while.

## Report a bug or ask for a feature

- Use the [issue forms](https://github.com/advenimus/Zonewright/issues/new/choose).
- Before you build a big feature, open an issue and talk about it first. It may not fit the app.
- Do not report a security problem in a public issue. Follow the [security policy](SECURITY.md).

## Make a change

[Build it yourself](../README.md#build-it-yourself) says what you need, and [where things are](../README.md#where-things-are) shows the layout of the code.

- Keep pull requests small and focused, with one topic each.
- Add or update tests when you change behavior. A bug fix should come with a test that fails without it.
- Before you open a pull request, run `scripts/check.sh`. [Contribute](../README.md#contribute) says what it runs.
- If you change how windows are found, moved or resized, also run the checks [against real macOS](../README.md#test-against-real-macos).

## Commits and pull requests

Write commit messages and pull request titles as `<type>: <description>`. The types are `feat`, `fix`, `refactor`, `docs`, `test`, `chore`, `perf` and `ci`.

- Pull requests are squash merged into `master`.
- The `check` job must pass.
- If you are an outside contributor, your first run waits until the maintainer approves it.

## License of your work

Zonewright is under the [GPL-3.0](../LICENSE), and so is what you contribute.

- Send only your own work.
- Do not copy code or assets from other window managers unless their license allows it. If you do, name the source and its license in the pull request.

Everyone taking part follows the [code of conduct](CODE_OF_CONDUCT.md).
