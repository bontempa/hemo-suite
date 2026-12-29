# See the apps in action

Explore four app interfaces using example data or cropped previews with sensitive fields omitted. Hemogate appears by its existing app mark only because its source revision includes no screenshot.

![Hemo Suite montage: system metrics in hemovane, Docker stacks in hemodock, file browsing in hemofiles, and media search review in hemoscout. Hemogate appears by its app mark.](../assets/hero.webp)

[Play the animated tour (9.2 seconds)](../assets/tour.gif), or open any still below. The tour plays once and shows the same four interfaces; it isn’t a recording of a running suite.

| App | Static preview | Public screenshot source | Public app mark source |
| --- | --- | --- | --- |
| hemovane | [System metrics](../assets/hemovane-preview.webp) | [`docs/web-dark.png`](https://github.com/bontempa/hemovane/blob/9fab2bd9d90ac005373805e4079dd0a9a4616597/docs/web-dark.png) | [`logo.svg`](https://github.com/bontempa/hemovane/blob/9fab2bd9d90ac005373805e4079dd0a9a4616597/logo.svg) |
| hemodock | [Docker stack controls](../assets/hemodock-preview.webp) | [`docs/stacks.png`](https://github.com/bontempa/hemodock/blob/af413aa7ba2cb7f5347e4acd43ee267ff7ffd198/docs/stacks.png) | [Favicon in `page.blood`](https://github.com/bontempa/hemodock/blob/af413aa7ba2cb7f5347e4acd43ee267ff7ffd198/page.blood#L26) |
| hemofiles | [File list and volume sidebar](../assets/hemofiles-preview.webp) | [`docs/overview.png`](https://github.com/bontempa/hemofiles/blob/2a229bbf6c4fcfb1ccb0f5b8f2d0ba4eba72d684/docs/overview.png) | [Header mark in `web/index.html`](https://github.com/bontempa/hemofiles/blob/2a229bbf6c4fcfb1ccb0f5b8f2d0ba4eba72d684/web/index.html#L18) |
| hemoscout | [Media search and waiting counts](../assets/hemoscout-preview.webp) | [`docs/overview.png`](https://github.com/bontempa/hemoscout/blob/a86d9ce900b266af100377ca82a177272fffffd9/docs/overview.png) | [`docs/logo.svg`](https://github.com/bontempa/hemoscout/blob/a86d9ce900b266af100377ca82a177272fffffd9/docs/logo.svg) |
| hemogate | App mark only | No screenshot at the pinned revision | [Header mark in `gate_ui.blood`](https://github.com/bontempa/hemogate/blob/8ac7e8a287fe781eb7f02c36c01c570f13aa1db7/gate_ui.blood#L50) |

## What the previews show

Hemovane’s upstream README identifies its screenshot data as invented. Hemoscout’s counts match its [fictional screenshot fixture](https://github.com/bontempa/hemoscout/blob/a86d9ce900b266af100377ca82a177272fffffd9/docs/preview.py#L36-L52). Hemofiles shows folder names from its [test fixture](https://github.com/bontempa/hemofiles/blob/2a229bbf6c4fcfb1ccb0f5b8f2d0ba4eba72d684/tests/browser.cjs#L315-L324), with disk usage and file timestamps removed. The hemodock preview omits the machine name, paths, counts and telemetry; `sample-web` and `sample-worker` are fictional labels added for this gallery.

## Image credits and licenses

The screenshots and marks come from Alexandre Bontemps’ upstream app repositories. The montage and tour crop and resize them; they don’t introduce a suite logo. The original MIT license notices accompany the [hemodock](../assets/licenses/hemodock-MIT.txt), [hemofiles](../assets/licenses/hemofiles-MIT.txt), [hemogate](../assets/licenses/hemogate-MIT.txt), [hemoscout](../assets/licenses/hemoscout-MIT.txt), and [hemovane](../assets/licenses/hemovane-MIT.txt) assets. The gallery also keeps the upstream [hemofiles third-party notice](../assets/licenses/hemofiles-THIRD_PARTY.md).
