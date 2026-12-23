# Building Marvels of Malaysia

Source for a 15:00 narrated documentary (1920x1080, 30 fps) made with Remotion.

## Build

    npm install
    node scripts/plan.mjs       # shot plan to out/plan.json
    python3 scripts/mix.py      # narration, music and subtitles
    node scripts/render.mjs     # picture in 18 parts; run again to resume
    cd out
    for f in part_*.mp4; do echo "file $f"; done > parts.txt
    ffmpeg -f concat -i parts.txt -i mix.wav -c:v copy -c:a aac -b:a 256k -movflags +faststart Building_Marvels_of_Malaysia.mp4

Delete `out/part_*.mp4` first if the source has changed.

## Pictures

There are no photographs of the landmarks. They are drawn, simplified illustrations and are not survey drawings.
Pictures marked "AI-generated illustration" are generic scenes and do not show real places or events.

## Main sources

| Chapter | Source |
| --- | --- |
| Istana Lama Seri Menanti | https://en.wikipedia.org/wiki/Istana_Seri_Menanti , https://libmast.utm.my/Record/utm.eprints-77039/Description |
| Penang Bridge | https://en.wikipedia.org/wiki/Penang_Bridge |
| Blue Mosque, Shah Alam | https://en.wikipedia.org/wiki/Sultan_Salahuddin_Abdul_Aziz_Mosque |
| KL Tower | https://en.wikipedia.org/wiki/Kuala_Lumpur_Tower , https://www.thestar.com.my/news/community/2006/09/21/jelutong-tree-now-a-centrepiece |
| Petronas Towers | https://en.wikipedia.org/wiki/Petronas_Towers |
| Langkawi Sky Bridge | https://en.wikipedia.org/wiki/Langkawi_Sky_Bridge , https://structurae.net/en/structures/langkawi-sky-bridge |
| SMART Tunnel | https://en.wikipedia.org/wiki/SMART_Tunnel , https://malaymail.com/news/malaysia/2026/10/29/a-road-when-its-dry-a-river-when-it-pours-how-kls-smart-tunnel-switches-from-highway-to-flood-channel/240340 |
| Bakun Dam | https://en.wikipedia.org/wiki/Bakun_Dam , https://sarawakenergy.com/bakun-hydroelectric-plant |
| Second Penang Bridge | https://en.wikipedia.org/wiki/Sultan_Abdul_Halim_Muadzam_Shah_Bridge , https://www.arup.com/projects/second-penang-bridge |
| Merdeka 118 | https://en.wikipedia.org/wiki/Merdeka_118 , https://www.arup.com/projects/merdeka-118/ , https://news.samsungcnt.com/en/features/engineering-construction/2024-09-merdeka-118-an-engineering-marvel-and-the-worlds-second-tallest-building/ |

## Check before commercial release

- The Petronas Twin Towers design is claimed as a trademark; get advice before using it commercially.
- Remotion requires a paid company licence for larger for-profit organisations.
- Confirm that your plans for the AI voice, music and pictures allow commercial use.
