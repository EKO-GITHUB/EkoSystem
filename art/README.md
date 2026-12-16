# EkoSystem artwork

The silver E, satchel and coins share a four-point star and midnight background. These PNGs are the original square sources created for EKO with OpenAI’s built-in image generation tool. Only the small TGA exports ship in the ZIP.

| Source | In-game use | Export |
| --- | --- | --- |
| [<img src="EkoSystem.png" width="72" alt="Silver E and star">](EkoSystem.png) | AddOns parent, settings and minimap | [EkoSystem.tga](../EkoUI/Media/EkoSystem.tga) |
| [<img src="EkoBags.png" width="72" alt="Satchel">](EkoBags.png) | AddOns child, module tab, inventory strip and item fallback | [EkoBags.tga](../EkoBags/Media/EkoBags.tga) |
| [<img src="Merchant.png" width="72" alt="Stack of coins">](Merchant.png) | Merchant launcher and review panel | [Merchant.tga](../EkoBags/Media/Merchant.tga) |

## Export

From the repository root with ImageMagick 7, repeat the following for the desired source and destination. The vertical conversion and orientation flag together store the bottom row first in this encoder. Inspect the decoded image at 20, 24, 28 and 32 pixels, including in WoW. Never normalize line endings in binary assets.

```sh
magick art/EkoSystem.png -strip -resize 64x64 -alpha off -type TrueColor -depth 8 -compress None -flip -orient BottomLeft EkoUI/Media/EkoSystem.tga
magick art/EkoBags.png -strip -resize 64x64 -alpha off -type TrueColor -depth 8 -compress None -flip -orient BottomLeft EkoBags/Media/EkoBags.tga
magick art/Merchant.png -strip -resize 64x64 -alpha off -type TrueColor -depth 8 -compress None -flip -orient BottomLeft EkoBags/Media/Merchant.tga
```

See the [design language](../docs/DESIGN_LANGUAGE.md) for sizing and usage. Native item icons are requested from the running game. No Blizzard or third-party addon artwork is bundled.

## Generation record

<details>
<summary>EkoSystem.png — exact prompt</summary>

```text
Create a single final production icon for the EkoSystem World of Warcraft addon by EKO. Exact square 1:1, opaque, full bleed. A premium, bold, minimalist fantasy game interface glyph in bright cool moon-silver on a plain very dark midnight-blue background (#081427). Perfect legibility at tiny 20 x 20 px, especially high contrast. Restrained celestial styling: one tiny sharp glint, slight satin silver value gradient over the solid light shape, with one soft blue shadow immediately underneath. Clean precise vector-like graphic silhouette with substantial thick strokes, large simple negative spaces, confident geometric curves and pointed serif tips, minimal modeling. Severe simplicity. Almost two-tone. Fill around 80 percent of the square with the glyph in both axes; even clear margin all around. Front-facing, flat, centered optical balance. Keep a plain background. No borders, no enclosing shapes or medallions, no camera perspective, no rounded rectangle, no label, no signature, no UI mockup. No emerald, green, teal, cyan, gold, jewels, gems, crystals, facets, filigree, decorative clutter, ray effects or texture.
Subject: one iconic bold uppercase Roman capital letter E in luminous moon silver, broad upright left spine and three unmistakable horizontal arms. Custom elegant short wedge serifs on the terminals, shorter middle arm, wide dark gaps. A single bold four-pointed North Star in silver is nestled in the open space just to the RIGHT of the short middle arm, aligned with its tip and staying completely separate from all three strokes. Only the letter E and this one celestial spark. No other letters, no crescent, no circle. Aim for a unique fantasy publisher monogram.
```

</details>

<details>
<summary>EkoBags.png — exact prompt</summary>

```text
Create a single final production icon for the EkoSystem World of Warcraft addon by EKO. Exact square 1:1, opaque, full bleed. A premium, bold, minimalist fantasy game interface glyph in bright cool moon-silver on a plain very dark midnight-blue background (#081427). Perfect legibility at tiny 20 x 20 px, especially high contrast. Restrained celestial styling: one tiny sharp glint, slight satin silver value gradient over the solid light shape, with one soft blue shadow immediately underneath. Clean precise vector-like graphic silhouette with substantial thick strokes, large simple negative spaces, confident geometric curves and pointed serif tips, minimal modeling. Severe simplicity. Almost two-tone. Fill around 80 percent of the square with the glyph in both axes; even clear margin all around. Front-facing, flat, centered optical balance. Keep a plain background. No borders, no enclosing shapes or medallions, no camera perspective, no rounded rectangle, no label, no signature, no UI mockup. No emerald, green, teal, cyan, gold, jewels, gems, crystals, facets, filigree, decorative clutter, ray effects or texture.
Subject: one bold iconic travel satchel glyph. Squat rectangular silver bag with a simple curved handle and rounded lower corners, a flap defined by a broad dark navy curved cut line, and a single large midnight-blue four-pointed North Star cutout in the center of the solid silver flap as a clasp. Full, bright, solid silver silhouette. No letters, no buckles, no straps, no extra objects.
```

</details>

<details>
<summary>Merchant.png — exact prompt</summary>

```text
Create a single final production icon for the EkoSystem World of Warcraft addon by EKO. Exact square 1:1, opaque, full bleed. A premium, bold, minimalist fantasy game interface glyph in bright cool moon-silver on a plain very dark midnight-blue background (#081427). Perfect legibility at tiny 20 x 20 px, especially high contrast. Restrained celestial styling: one tiny sharp glint, slight satin silver value gradient over the solid light shape, with one soft blue shadow immediately underneath. Clean precise vector-like graphic silhouette with substantial thick strokes, large simple negative spaces, confident geometric curves and pointed serif tips, minimal modeling. Severe simplicity. Almost two-tone. Fill around 80 percent of the square with the glyph in both axes; even clear margin all around. Front-facing, flat, centered optical balance. Keep a plain background. No borders, no enclosing shapes or medallions, no camera perspective, no rounded rectangle, no label, no signature, no UI mockup. No emerald, green, teal, cyan, gold, jewels, gems, crystals, facets, filigree, decorative clutter, ray effects or texture.
Subject: an iconic stack of three broad thick silver coins viewed nearly straight on with a slight view of the top. One large silver coin overlaps on the lower right, facing the viewer perfectly head-on, with a large simple dark blue four-pointed North Star cut out of its center. Use wide midnight blue gaps between the coins for separation. Strong bright, solid shapes. No currency mark, no letters, no numbers, no extra objects.
```

</details>
