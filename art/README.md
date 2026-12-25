# EkoSystem artwork

The silver E, satchel, coins, pin and wrench share a four-point star and midnight background. These PNGs are the original square sources created for EKO with OpenAI’s built-in image generation tool. The pin, wrench and settings sheet are original hand-authored SVGs. Only TGA exports ship in the ZIP. The previous Minimap.png and Modules.png remain here for reference.

| Source | In-game use | Export |
| --- | --- | --- |
| [<img src="EkoSystem.png" width="72" alt="Silver E and star">](EkoSystem.png) | AddOns parent, settings and minimap | [EkoSystem.tga](../EkoUI/Media/EkoSystem.tga) |
| [<img src="EkoBags.png" width="72" alt="Satchel">](EkoBags.png) | AddOns child and inventory header | [EkoBags.tga](../EkoBags/Media/EkoBags.tga) |
| [<img src="Merchant.png" width="72" alt="Stack of coins">](Merchant.png) | AddOns child, merchant launcher and review panel | [EkoMerchants.tga](../EkoUI/Media/EkoMerchants.tga) |
| [<img src="EkoTools.svg" width="72" alt="Wrench and star">](EkoTools.svg) | EkoTools AddOns entry | [EkoTools.tga](../EkoTools/Media/EkoTools.tga) |
| [<img src="EkoMaps.svg" width="72" alt="Pin with star cutout">](EkoMaps.svg) | EkoMaps AddOns entry and places panel | [EkoMaps.tga](../EkoMaps/Media/EkoMaps.tga) |
| [<img src="EkoSocial.svg" width="72" alt="Heart and star">](EkoSocial.svg) | EkoSocial AddOns entry and emote preview | [EkoSocial.tga](../EkoSocial/Media/EkoSocial.tga) |
| [SocialGlyph.svg](SocialGlyph.svg) | Core EkoSocial navigation, search and settings | [SocialGlyph.tga](../EkoUI/Media/SocialGlyph.tga) |
| [<img src="EkoMinimaps.svg" width="72" alt="Ring with two buttons and a star">](EkoMinimaps.svg) | EkoMinimaps AddOns entry | [EkoMinimaps.tga](../EkoMinimaps/Media/EkoMinimaps.tga) |
| [MinimapGlyph.svg](MinimapGlyph.svg) | Core EkoMinimaps navigation, search and settings | [MinimapGlyph.tga](../EkoUI/Media/MinimapGlyph.tga) |
| [Settings.svg](Settings.svg) | Navigation, module and control symbols | [Settings.tga](../EkoUI/Media/Settings.tga) |
| [Travel.svg](Travel.svg) | Travel, dungeon entrance and library book markers | [Travel.tga](../EkoUI/Media/Travel.tga) |
| [Services.svg](Services.svg) | Service, trainer, vendor and crafting station markers | [Services.tga](../EkoUI/Media/Services.tga) |

The heart and four-point star are original hand-authored SVGs. Exported with ImageMagick at 64 × 64 with bottom-left origin, the AddOns icon is opaque 24-bit and the 1.85-unit outline is a 32-bit white alpha mask. Both are uncompressed. The separate mask keeps the 32 existing sheet cells intact when EkoSocial is missing. Inspected at 20 and 24 units respectively.

The EkoMinimaps ring, its two round buttons and the star are original hand-authored SVGs. The AddOns icon is opaque 24-bit and the 1.85-unit outline is a 32-bit white alpha mask, both 64 × 64 and uncompressed. The separate mask leaves the full settings sheet unchanged. Inspected at 20 and 24 units respectively.

The six original hand-drawn map symbols share the 24-unit settings grid and 1.85-unit stroke. The wing, star portal, sailboat and signpost occupy successive 64-pixel cells in the first row. The open book and the crenellated gate for dungeons and raids start the second row. The white mask takes the suite's silver tint and ink contour at runtime. Inspect the exported sheet at 80 × 40, 64 × 32 and 48 × 24.

The 16 service symbols are original hand-drawn outlines on the same 24-unit grid with the 1.85-unit stroke. In source order they are a bed, envelope, gavel, horseshoe, crossed swords, ankh, standing stone, mortarboard, hammer, sword, mortar, apple, arrow, crate, flask and anvil. Each fills a 64-pixel cell of a 4 × 4 sheet. Bankers and repairs reuse the bank and wrench from Settings.svg. Marker positions come from the Questie team. No Questie artwork is used. Inspect the sheet at 64 × 64, where each symbol is 16 pixels.

The 32 line symbols are drawn in source order. Each occupies a 64-pixel square with transparent margins. Keep the names and indices in EkoUI/Widgets.lua aligned with the SVG. The export keeps the white channel uniform to avoid dark edges when tinting.

The EkoMaps pin replaces the unused star at cell 30 in Settings.svg. Its outline also marks personal pins on the map. The compass marks a destination. Both use the shared settings sheet.

Map markers reuse the pin and compass masks with a one-unit ink contour for legibility. The expand and restore symbols use paired two-unit corner strokes drawn by `W.ButtonSkin`. No additional image files ship.

The rotating waypoint arrow is original EkoUI line art in [W.Waypoint](../EkoUI/Widgets.lua). Two white strokes meet above a silver shaft on midnight. The widget rotates the endpoints around the center in UI units. It needs no image export or external asset.

The terrain preview loads the player’s own game textures by file ID. See [terrain data](../docs/research/map-art.md) for the source builds and index generator. No terrain images are exported or packaged.

The dotted borders reuse the dot of the `info` symbol in [Settings.tga](../EkoUI/Media/Settings.tga). `W.MapDot` draws the same mask twice for the ink rim and white center.

The exploration checklist uses the existing `check` glyph from the same sheet in green. The map highlights use translucent rectangular fills over the [discovery grid](../docs/research/map-art.md). No additional image export is needed.

The EkoBags header uses the hand-drawn `bank` glyph in [Settings.svg](Settings.svg). Its triangular roof, four columns and base replace the unused key in the fifth cell of the last row. It ships in the shared [Settings.tga](../EkoUI/Media/Settings.tga) export.

The saved character bank reuses the same building glyph. `W.ReadOnlySlot` loads saved item icon IDs and the client’s `Interface\Common\WhiteIconFrame` quality border from Blizzard’s `ItemButtonTemplate.xml` at runtime. Neither is exported.

The settings update indicator combines the existing `down` chevron with a stem and baseline drawn by `W.UpdateIcon`. It reuses Settings.tga without a separate export.

The original bin silhouette in [Widgets.lua](../EkoUI/Widgets.lua) uses silver and midnight rectangles. `W.JunkBadge` uses the 13-unit version on item slots. `W.DropTarget` draws the same bin at twice the size and uses the existing `check` and `reset` symbols from Settings.tga for the other two bag actions. No additional export is needed.

Inventory section icons come from the game at runtime. The native bag button’s `GetBagIcon` supplies the equipped bag texture and the client’s backpack and keyring icons. No game art is exported or bundled.

## Export

From the repository root with ImageMagick 7, repeat the following for the desired source and destination. The vertical conversion and orientation flag together store the bottom row first in this encoder. Inspect the decoded image at 20, 24, 28 and 32 pixels, including in WoW. Never normalize line endings in binary assets.

```sh
magick art/EkoSystem.png -strip -resize 64x64 -alpha off -type TrueColor -depth 8 -compress None -flip -orient BottomLeft EkoUI/Media/EkoSystem.tga
magick art/EkoBags.png -strip -resize 64x64 -alpha off -type TrueColor -depth 8 -compress None -flip -orient BottomLeft EkoBags/Media/EkoBags.tga
magick art/Merchant.png -strip -resize 64x64 -alpha off -type TrueColor -depth 8 -compress None -flip -orient BottomLeft EkoUI/Media/EkoMerchants.tga
magick -density 384 art/EkoTools.svg -strip -resize 64x64 -alpha off -type TrueColor -depth 8 -compress None -flip -orient BottomLeft EkoTools/Media/EkoTools.tga
magick -density 384 art/EkoMaps.svg -strip -resize 64x64 -alpha off -type TrueColor -depth 8 -compress None -flip -orient BottomLeft EkoMaps/Media/EkoMaps.tga
magick -density 384 art/EkoMinimaps.svg -strip -resize 64x64 -alpha off -type TrueColor -depth 8 -compress None -flip -orient BottomLeft EkoMinimaps/Media/EkoMinimaps.tga
magick -background none -density 384 art/MinimapGlyph.svg -resize 64x64! -channel RGB -evaluate set 100% +channel -alpha on -type TrueColorAlpha -depth 8 -strip -compress None -flip -orient BottomLeft EkoUI/Media/MinimapGlyph.tga
magick -background none -density 384 art/Settings.svg -resize 512x256! -channel RGB -evaluate set 100% +channel -alpha on -type TrueColorAlpha -depth 8 -strip -compress None -flip -orient BottomLeft EkoUI/Media/Settings.tga
magick -background none -density 384 art/Travel.svg -resize 256x128! -channel RGB -evaluate set 100% +channel -alpha on -type TrueColorAlpha -depth 8 -strip -compress None -flip -orient BottomLeft EkoUI/Media/Travel.tga
magick -background none -density 384 art/Services.svg -resize 256x256! -channel RGB -evaluate set 100% +channel -alpha on -type TrueColorAlpha -depth 8 -strip -compress None -flip -orient BottomLeft EkoUI/Media/Services.tga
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

<details>
<summary>Minimap.png — exact prompt</summary>

```text
Create a single square production game UI bitmap for EkoSystem by EKO, opaque, full bleed. A silver minimap compass icon in a minimalist celestial fantasy style. Deep very dark midnight-blue background (#081427), uniform to each edge. One thick, perfectly circular, luminous silver ring surrounding a bold, clean four-pointed silver compass star with a long north tip. Crisp midnight gaps between star and circle. Minimal tonal shading in silver with cool satin highlights, a subtle blue shadow, very strong almost two-tone silhouette. Centered flat front view. Fill 82% of the square in each direction. Must remain immediately legible at 24x24. No letters, no text, no numbers, no card or frame outside the circular compass, no jewels, no colored accents, no green, no gold, no filigree or decorative clutter.
```

</details>

<details>
<summary>Modules.png — exact prompt</summary>

```text
Create a single square 1:1, opaque, precisely gridded sprite sheet of nine different silver game interface glyphs for EkoSystem by EKO. Use a mathematically even 3 columns by 3 rows grid of NINE equal square cells, completely seamless deep dark midnight blue (#081427) background across the whole image. No cell borders, no gridlines, no edges, no labels, letters, numbers or text anywhere. Center each symbol exactly in the middle of its own cell, one per cell. Leave generous dark breathing room: no icon exceeds 66% width or height of its cell. All icons have the same size, visual mass and style. Simple boldly filled and sharply defined light silver silhouettes, satin moonlight shading with a slight cool blue shadow, minimal celestial fantasy gaming style. Very high contrast and thick solid shapes with just one or two large negative cutouts. No hairlines, no tiny details, no colored accents, no green, no gold, no perspective. Each must be recognizable at 20x20. Exactly these symbols in reading order:
Top row left: three stylized player busts as a group. Top row center: a single floating thick horizontal rectangular health bar below a small downward triangle. Top row right: a row of three chunky numbered-key-like square action buttons with NO lettering.
Middle row left: one large crescent moon beside a diamond star. Middle row center: simple satchel with round raised handle, silver flap and star clasp. Middle row right: classic thick hourglass with sand.
Bottom row left: one speech bubble with two horizontal cutouts. Bottom row center: simple wrench lying diagonally. Bottom row right: simple cogwheel with circular center hole.
The centers must be at 1/6, 3/6 and 5/6 in both axes. No other objects.
```

</details>
