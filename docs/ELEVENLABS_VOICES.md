# ElevenLabs voices - inventory and casting

The voices in the user's ElevenLabs account, read on 2026-12-02 with read-only requests (`GET /v1/voices`), and
how *Chicago, 1932* uses them. Nothing here creates, edits, clones or deletes a voice. Casting beyond what is
marked *established* is Claude's proposal for incidental townsfolk and stays subject to the user's approval.

## Established character voices (never replaced automatically)

| Character | Voice | Voice ID |
| --- | --- | --- |
| Danny "Dimes" Mercer | Danny "Dimes" Mercer | `6fWIqx8LhfF4dga0Rcjh` |
| Rourke - the boss | Rourke - The Boss | `DiAI4FeM1yynN0W9Ems0` |
| Augie - the Copper Owl's bartender | Augie - Copper Owl Bartender | `vdrfprs7rlxmbCHQ3A06` |
| Eddie - the gun dealer | Eddie  - The Gun Dealer | `4GYbwpr5Ndt2VxEypJ9o` |
| The Bird - the Copper Owl's singer | The Bird - Copper Owl Singer | `lhZ2y2xXabTTF2I4CUxc` |

The user's own recordings of Danny's monologue and of Rourke, Augie, Eddie and the Bird stay the recordings of
those moments; these voices are used only for new short lines of the same people (M017: Augie's hellos at the bar).
No other named character has a voice yet (Leo, Quilty, Leon, Walt, Dutch, Mr. Feeney, Kaz, Novak, Sal, Lindqvist,
Lefty...): their lines stay text until the user casts them.

Saved and kept, not cast: Miller `v35eKafjnDKMrFqUAj82`, Hunter / Ada `ral6VzPRIbrGHUj22BzM`, Eli Walker
`la3ZAVeXlCQswvU4CJLE` (and the account's other own voices below). Voice availability is not a reason to write
dialogue for anyone.

## The townsfolk pool (incidental people only)

A small reusable set of the account's premade voices with American accents, chosen by the speaker's look and
role in the game (`src/voices/voice_cast.gd`). A recorded line is only played by someone of the same kind (a
woman's line never comes out of a man), otherwise the words stay on screen alone.

| Pool role | Voice | Voice ID | Labels |
| --- | --- | --- | --- |
| older men (drunks, regulars) | Bill - Wise, Mature, Balanced | `pqHfZKP75CvOlQylNhV4` | male, old, american |
| beat cops and the hotel doorman | Brian - Deep, Resonant and Comforting | `nPczCjzI2devNBz1zQrb` | male, middle_aged, american |
| workers, foremen, drivers | Callum - Husky Trickster | `N2lVS1w4EtoT3dr4eOWO` | male, middle_aged, american |
| men about town (patrons, couples, cinema queue) | Chris - Charming, Down-to-Earth | `iP95p4xoKVk53GoZ742B` | male, middle_aged, american |
| young women (couples, the dance hall) | Jessica - Playful, Bright, Warm | `cgSgspJ2msm6clMCkdW9` | female, young, american |
| older women (churchgoers, regulars) | Matilda - Knowledgable, Professional | `XrExE9yKIg1WjnnlVkGX` | female, middle_aged, american |
| women about town | Sarah - Mature, Reassuring, Confident | `EXAVITQu4vr4xnSDxMaL` | female, young, american |
| young men (the newsboy, vendors) | Will - Relaxed Optimist | `bIHbv24MWmeRgasZH58o` | male, young, american |

## Every voice in the account (35)

| Name | Voice ID | Type | Gender / age / accent | Used for | Description |
| --- | --- | --- | --- | --- | --- |
| Augie - Copper Owl Bartender | `vdrfprs7rlxmbCHQ3A06` | generated | middle-aged | Augie, the Copper Owl's bartender (established) | Male character voice, age 45–50. Warm mid-range tenor with a slightly nasal edge and an authentic 1930s Chicago accent. Quick conversational delivery, expres... |
| Bjarne Basse Mikkelsen - Chief Cook | `osNiFqmi7q2bEwkw5Jz7` | generated | en-danish | - | Danish male, 58. Deep, weathered, gravelly baritone with a strong Copenhagen accent when speaking English. Former merchant sailor and experienced submarine c... |
| Danny "Dimes" Mercer | `6fWIqx8LhfF4dga0Rcjh` | generated | middle-aged / en-irish | Danny "Dimes" Mercer (established) | Spoken male voice, age 30–35. Low-mid baritone, smoky, gravelly, naturally raspy. Authentic working-class 1930s Chicago accent. Dry streetwise humor, cynical... |
| Eddie  - The Gun Dealer | `4GYbwpr5Ndt2VxEypJ9o` | generated | old | Eddie, the gun dealer (established) | Male character voice, age 55–60. Deep, dry, gravelly baritone with a weathered 1930s Chicago working-class accent. Slow, economical speech, slightly scratchy... |
| Elias 'Eli' Walker | `la3ZAVeXlCQswvU4CJLE` | generated | - | Eli Walker - saved, not cast | Elias "Eli" Walker, 41, is a former carpenter and outdoorsman with strong hands, a warm smile, and an easygoing sense of humor. Practical, resourceful, and q... |
| Hunter - Ada - Smooth, sultry, sophisticated and quietly dangerous | `ral6VzPRIbrGHUj22BzM` | generated | - | Hunter / Ada - saved, not cast | Smooth, sultry, sophisticated and quietly dangerous. A mature female voice with a subtle husky warmth, measured confidence, dry wit and an air of mystery. Se... |
| Miller - Second in command | `v35eKafjnDKMrFqUAj82` | generated | - | Miller - saved, not cast | A seasoned British submarine officer in his mid-40s. Calm, intelligent, quietly authoritative, with a deep, warm, slightly gravelly voice and a subtle North... |
| Rourke - The Boss | `DiAI4FeM1yynN0W9Ems0` | generated | - | Rourke (established) | Male character voice, age 55–65. Deep, resonant bass-baritone, slightly gravelly with a rich, weathered texture. Authentic 1930s Chicago Irish-American worki... |
| The Architect | `pFvFbbPJBLEbbipoq5Lq` | generated | - | - | A calm, intelligent American man in his early 50s. His voice is smooth, medium-low, slightly dry and unnervingly controlled. He speaks slowly and deliberatel... |
| The Bird - Copper Owl Singer | `lhZ2y2xXabTTF2I4CUxc` | generated | - | The Bird, the Copper Owl's singer (established) | Female character voice, age 30–40. Rich, smoky low contralto, velvety and slightly husky, with an authentic 1930s Chicago American accent. Sultry, witty, con... |
| Bruce | `oWkrg9oYgops1oFQKi3y` | professional | male / middle aged / australian | - | Australia, Male Voice, Calm and Relaxing. |
| Gideon - Pirate | `Xq2dbIWNPChFB77imiDe` | professional | male / middle aged / irish | - | A spirited, sea-worn voice with rugged charm—rich with adventure, ready to trade tales, deliver playful curses or hard-earned wisdom, and guide listeners thr... |
| Kira - Video Game, Bold & Cinematic | `W3C2vBPukr5b5jvoXhPK` | professional | female / young / american | - | A bold, cinematic voice built for video game characters, animation, and interactive storytelling. Sharp wit, powerful delivery, and dramatic range — from qui... |
| Maxim - Russian Accented English | `IGRoDkfYV2Frq7Ly0PRu` | professional | male / middle aged / russian | - | Authentic English-speaking male voice with a strong, recognizable Russian accent and a natural, neutral, calm, confident delivery. Rich baritone tone, expres... |
| Adam - Dominant, Firm | `pNInz6obpgDQGcFmaJgB` | premade | male / middle aged / american | - | A bright tenor pitch that immediately cuts through. The delivery is brash and openly confident, speaking with unwavering certainty and a slightly aggressive... |
| Alice - Clear, Engaging Educator | `Xb7hH8MSUJpSbSDYk0k2` | premade | female / middle aged / british | - | Clear and engaging, friendly woman with a British accent suitable for e-learning. |
| Bella - Professional, Bright, Warm | `hpp4J3VqNfWAUOO0d1Us` | premade | female / middle aged / american | - | This voice is warm, bright, and professional, characterized by a Standard American accent and a polished, narrative quality. It features a medium-high pitch... |
| Bill - Wise, Mature, Balanced | `pqHfZKP75CvOlQylNhV4` | premade | male / old / american | Pool: older men (drunks, regulars) | Friendly and comforting voice ready to narrate your stories. |
| Brian - Deep, Resonant and Comforting | `nPczCjzI2devNBz1zQrb` | premade | male / middle aged / american | Pool: beat cops and the hotel doorman | Middle-aged man with a resonant and comforting tone. Great for narrations and advertisements. |
| Callum - Husky Trickster | `N2lVS1w4EtoT3dr4eOWO` | premade | male / middle aged / american | Pool: workers, foremen, drivers | Deceptively gravelly, yet unsettling edge. |
| Charlie - Deep, Confident, Energetic | `IKne3meq5aSn9XLyUdCD` | premade | male / young / australian | - | A young Australian male with a confident and energetic voice. |
| Chris - Charming, Down-to-Earth | `iP95p4xoKVk53GoZ742B` | premade | male / middle aged / american | Pool: men about town (patrons, couples, cinema queue) | Natural and real, this down-to-earth voice is great across many use-cases. |
| Daniel - Steady Broadcaster | `onwK4e9ZLuTAKqWW03F9` | premade | male / middle aged / british | - | A strong voice perfect for delivering a professional broadcast or news story. |
| Eric - Smooth, Trustworthy | `cjVigY5qzO86Huf0OWal` | premade | male / middle aged / american | - | A smooth tenor pitch from a man in his 40s - perfect for agentic use cases. |
| George - Warm, Captivating Storyteller | `JBFqnCBsd6RMkjVDRZzb` | premade | male / middle aged / british | - | Warm resonance that instantly captivates listeners. |
| Harry - Fierce Warrior | `SOYHLrjzK2X1ezoPC6cr` | premade | male / young / american | - | An animated warrior ready to charge forward. |
| Jessica - Playful, Bright, Warm | `cgSgspJ2msm6clMCkdW9` | premade | female / young / american | Pool: young women (couples, the dance hall) | Young and popular, this playful American female voice is perfect for trendy content. |
| Laura - Enthusiast, Quirky Attitude | `FGY2WhTYpPnrIDTdsKH5` | premade | female / young / american | - | This young adult female voice delivers sunny enthusiasm with a quirky attitude. |
| Liam - Energetic, Social Media Creator | `TX3LPaxmHKxFdv7VOQHJ` | premade | male / young / american | - | A young adult with energy and warmth - suitable for reels and shorts. |
| Lily - Velvety Actress | `pFZP5JQG7iQjIQuC4Bku` | premade | female / middle aged / british | - | Velvety British female voice delivers news and narrations with warmth and clarity. |
| Matilda - Knowledgable, Professional | `XrExE9yKIg1WjnnlVkGX` | premade | female / middle aged / american | Pool: older women (churchgoers, regulars) | A professional woman with a pleasing alto pitch. Suitable for many use cases. |
| River - Relaxed, Neutral, Informative | `SAz9YHcvj6GT2YYXdXww` | premade | neutral / middle aged / american | - | A relaxed, neutral voice ready for narrations or conversational projects. |
| Roger - Laid-Back, Casual, Resonant | `CwhRBWXzGAHq8TQ4Fs17` | premade | male / middle aged / american | - | Easy going and perfect for casual conversations. |
| Sarah - Mature, Reassuring, Confident | `EXAVITQu4vr4xnSDxMaL` | premade | female / young / american | Pool: women about town | Young adult woman with a confident and warm, mature quality and a reassuring, professional tone. |
| Will - Relaxed Optimist | `bIHbv24MWmeRgasZH58o` | premade | male / young / american | Pool: young men (the newsboy, vendors) | Conversational and laid back. |

Types: *generated* - designed in the account (Voice Design); *professional* - professional voice clones in the
account; *premade* - ElevenLabs' default voices. Models: the premade and professional voices list
`eleven_multilingual_v2` among their high-quality models; the generated voices list none (Voice Design voices work
with it). The key cannot list models (`models_read` is not granted), so M017 names `eleven_multilingual_v2`
explicitly for every line.

## M017: the lines made (2026-12-02)

Every line below is the game's own authored text with a trigger in play (the districts' regulars and delivery men,
the street's exchanges, the beat cops' remarks and warnings, Augie's hello) plus ten short reactions written for
M017 (cries at gunfire, shouts at a car). One request each, one candidate each, model `eleven_multilingual_v2`
named explicitly, the voices' own settings; converted to mono OGG with the silence trimmed and peaks at -3 dBFS
(`tools/voices/generate_lines.py`; the script of lines from `tools/voices/voice_script_writer.gd`; the record of
every request in `assets/audio/voice/generation_log.json`). Files: `assets/audio/voice/town/`, `voice/street/`,
`voice/augie/`; a file of the same name in `custom/audio/` replaces any of them.

| Voice | Role | Lines | Characters |
| --- | --- | --- | --- |
| Chris | man | 51 | 1660 |
| Callum | worker | 30 | 980 |
| Brian | cop | 27 | 839 |
| Sarah | woman | 18 | 532 |
| Bill | old man | 18 | 538 |
| Danny Mercer | danny | 15 | 239 |
| Matilda | older woman | 14 | 434 |
| Will | young man | 9 | 302 |
| Jessica | young woman | 8 | 226 |
| Augie | augie | 6 | 311 |
| | **total** | **196** | **6061** |

One sound effect was made with the sound-effects model `eleven_text_to_sound_v2` for a moment that had no
sound: `places/crate_down` (a crate set down at a door, 1.5 s, 17 credits).

Credits: by ElevenLabs' own count on each response, 6,061 characters of speech and 17 credits of effect -
6,078 at most, inside the 10,000 allowed for M017 (the earlier City Has a Voice used 458). The account's own
counters rose less while the lines were made (the subscription's count from 480 to 3,168; the usage statistics
likewise), so the figure above is the upper bound.


## M019: provisional casting for the underworld (for review)

Existing voices of the account only; none created, cloned or changed. Recorded: each character's greeting and the lines that carry their story (only the words in quotation marks), with `eleven_multilingual_v2`, one candidate each. The assignments are in `UnderworldTalk.VOICES`; a recording replaced in `custom/audio/voice/underworld/` takes priority.

| Character | Voice (id) | Why |
|---|---|---|
| Madame Odette Lavigne | Ada (`ral6VzPRIbrGHUj22BzM`, saved, first cast here) | "Smooth, sultry, sophisticated and quietly dangerous" |
| Lottie Sayers | Jessica (`cgSgspJ2msm6clMCkdW9`) | Young woman |
| Nell Brannigan | Matilda (`XrExE9yKIg1WjnnlVkGX`) | Older woman, tough |
| Clara Voss | Sarah (`EXAVITQu4vr4xnSDxMaL`) | Woman, measured |
| Gus | Callum (`N2lVS1w4EtoT3dr4eOWO`) | Working man |
| Sgt. Malloy | Bill (`pqHfZKP75CvOlQylNhV4`) | Older man |
| Mae | none (text) | No spare woman's voice |

All of these voices are also in the townsfolk pool, except Ada; permanent voices for the new characters are the user's decision.
