"""EmberState 24x24 pixel sprites. Source of truth for Figma and the Swift matrices.
Run: python3 design/sprites.py  -> writes design/sprites.json"""
import json, math, pathlib

PALETTE = {
    "A": "#E8A33D", "B": "#F6C667", "C": "#9A6238", "D": "#5E3A24", "S": "#E9DCC3",
    "E": "#A8462A", "F": "#E8742F", "G": "#7A6B5F", "H": "#3D3632",
    "O": "#EF7B2D", "Y": "#FFD873", "L": "#3E7BE0", "K": "#8FC4F5",
    "Q": "#2FD4E8", "R": "#E3FCFF", "U": "#1C6FA8",
    "M": "#C9CCD6", "N": "#6568AD", "P": "#3A3D72", "W": "#F6F4EA", "T": "#8E92A8",
    "I": "#6E8B3D", "J": "#C8402F", "V": "#8A5A3A", "X": "#B5835A", "Z": "#968676",
}

def grid():
    return [["."] * 24 for _ in range(24)]

def put(g, x, y, c):
    if 0 <= x < 24 and 0 <= y < 24:
        g[y][x] = c

def span(g, y, x0, x1, c):
    for x in range(x0, x1 + 1):
        put(g, x, y, c)

def mirror(g, y, half, c):          # span centred on the 11.5 axis
    span(g, y, 12 - half, 11 + half, c)

def rows(g):
    return ["".join(r) for r in g]

def fed(frame):
    g = grid()
    steam = [[(8,2),(9,3),(9,4),(8,5),(8,6),(12,1),(11,2),(11,3),(12,4),(12,5),(16,3),(15,4),(15,5),(16,6)],
             [(9,1),(8,2),(8,3),(9,4),(9,5),(11,1),(12,2),(12,3),(11,4),(11,5),(15,2),(16,3),(16,4),(15,5)]]
    for x, y in steam[frame]:
        put(g, x, y, "S")
    mirror(g, 8, 6, "B"); mirror(g, 9, 8, "B")          # food dome
    for x, y in [(8,9),(14,8),(16,9),(10,8)]:
        put(g, x, y, "A")
    mirror(g, 10, 10, "S"); mirror(g, 11, 10, "A")       # rim
    for y, h in [(12,9),(13,9),(14,8),(15,8),(16,7),(17,6),(18,4)]:
        mirror(g, y, h, "C")
        put(g, 11 + h, y, "D"); put(g, 10 + h, y, "D")
    mirror(g, 13, 7, "A")                                # glaze band
    mirror(g, 19, 3, "D"); mirror(g, 20, 4, "D")          # foot
    mirror(g, 22, 9, "H")                                # hearth stone
    return rows(g)

def settling(frame):
    g = grid()
    sparks = [[(9,8),(15,5),(12,11)], [(10,6),(14,9),(11,3)]]
    for x, y in sparks[frame]:
        put(g, x, y, "F")
    for y, h in [(14,3),(15,5),(16,7),(17,8),(18,9),(19,10),(20,10)]:
        mirror(g, y, h, "H")
    coals = [(10,14),(13,15),(8,16),(9,16),(15,16),(11,17),(12,17),(6,18),(7,18),(16,18),
             (17,18),(9,19),(14,19),(4,20),(11,20),(18,20)]
    for i, (x, y) in enumerate(coals):
        hot = (i + frame) % 3 == 0
        put(g, x, y, "F" if hot else "E"); put(g, x + 1, y, "E")
    for x, y in [(7,16),(14,17),(5,19),(17,19),(8,20),(15,20),(12,14)]:
        put(g, x, y, "G")
    mirror(g, 21, 11, "G"); mirror(g, 22, 8, "H")
    return rows(g)

def flame_layer(g, cx, top, bottom, width, c, lean):
    for y in range(top, bottom + 1):
        t = (y - top) / (bottom - top)                    # 0 tip -> 1 base
        w = width * math.sin(math.pi * (0.08 + 0.72 * t)) ** 1.1
        x = cx + lean * math.sin((1 - t) * 3.4) * 1.8
        span(g, y, round(x - w), round(x + w), c)

def fat_burn(frame):
    g = grid()
    lean = 1 if frame == 0 else -1
    flame_layer(g, 11.5, 2, 21, 8.2, "O", lean)
    flame_layer(g, 11.5, 7, 21, 5.6, "Y", -lean * 0.7)
    flame_layer(g, 11.5, 12, 21, 4.4, "L", lean * 0.4)
    flame_layer(g, 11.5, 16, 21, 2.2, "K", 0)
    for x, y in ([(5,5),(18,3)] if frame == 0 else [(6,3),(17,6)]):
        put(g, x, y, "O")
    mirror(g, 22, 7, "H")
    return rows(g)

def ketosis(frame):
    g = grid()
    c = 11.5
    for y in range(24):
        for x in range(24):
            dx, dy = abs(x - c), abs(y - c)
            star = math.sqrt(dx) + math.sqrt(dy)         # four-point spark
            r = math.hypot(dx, dy)
            if r < 2.0: g[y][x] = "R"
            elif star < (4.0 if frame == 0 else 3.7): g[y][x] = "Q"
            elif r < 4.6: g[y][x] = "Q" if (x + y + frame) % 2 == 0 else "U"
            elif (9.4 < r < 10.4) and (dx > 2.5 and dy > 2.5) and (x + y + frame) % 2 == 0: g[y][x] = "U"
    for x, y in ([(4,5),(19,18),(18,4)] if frame == 0 else [(5,18),(18,5),(4,4)]):
        put(g, x, y, "R")
    return rows(g)

def deep(frame):
    g = grid()
    for x, y in [(11,0),(12,0),(10,1),(13,1),(10,2),(13,2),(11,3),(12,3)]:
        put(g, x, y, "T")                                # hanging ring
    mirror(g, 4, 3, "M"); mirror(g, 5, 5, "M"); mirror(g, 6, 7, "N")
    for y in range(7, 18):
        mirror(g, y, 6, "P")
        for x in (5, 18):
            put(g, x, y, "M")
        for x in (8, 15):
            put(g, x, y, "N")
    # crescent moon inside the glass
    for y in range(8, 17):
        for x in range(9, 15):
            if math.hypot(x - 11.6, y - 12) <= 3.3 and math.hypot(x - 13.2, y - 11) > 2.8:
                g[y][x] = "W"
    for x, y in ([(14,9),(13,15)] if frame == 0 else [(14,14),(13,9)]):
        put(g, x, y, "M")
    mirror(g, 18, 7, "N"); mirror(g, 19, 5, "M"); mirror(g, 20, 6, "T"); mirror(g, 21, 6, "P")
    for x, y in ([(3,9),(20,14)] if frame == 0 else [(3,14),(20,9)]):
        put(g, x, y, "T")
    return rows(g)

def idle(_frame):
    g = grid()
    mirror(g, 18, 3, "G"); mirror(g, 19, 7, "H"); mirror(g, 20, 9, "H"); mirror(g, 21, 10, "G")
    for x, y in [(9,19),(12,19),(15,20),(7,20)]:
        put(g, x, y, "G")
    for x, y in [(13,6),(14,6),(15,6),(14,7),(13,8),(14,8),(15,8),(10,11),(11,11),(10,13),(11,13),(11,12)]:
        put(g, x, y, "G")                                # little "zZ"
    return rows(g)


def buddy(face):
    """16x16 ember creature. face: 0 full, 1 calm, 2 busy, 3 sparkly, 4 sleepy, 5 asleep."""
    g = [["."] * 16 for _ in range(16)]
    for y, h in [(3,1),(4,2),(5,3),(6,4),(7,5),(8,5),(9,6),(10,6),(11,6),(12,5),(13,4)]:
        for x in range(8 - h, 8 + h):
            g[y][x] = "F"
    for x, y in [(8,1),(8,2),(9,2)]:
        g[y][x] = "O"
    for y, h in [(10,3),(11,4),(12,3)]:
        for x in range(8 - h, 8 + h):
            g[y][x] = "Y"
    for x in (5, 10):
        if face in (4, 5):
            g[8][x] = "D"; g[8][x + (1 if x == 5 else -1)] = "D"
        else:
            g[7][x] = "D"; g[8][x] = "D"
            if face == 3: g[7][x] = "R"
    mouth = {0: [(6,10),(7,11),(8,11),(9,10)], 1: [(7,10),(8,10)], 2: [(7,10),(8,10),(7,11),(8,11)],
             3: [(6,10),(7,11),(8,11),(9,10)], 4: [(7,11),(8,11)], 5: [(8,10)]}[face]
    for x, y in mouth:
        g[y][x] = "D"
    for x in (4, 5, 10, 11):
        g[14][x] = "C"
    return ["".join(r) for r in g]

# Copied cell for cell from the Figma kit (page "00 Foundations" and Home v2).
FIGMA = {
    "soupPot": [
        [
            "............S...........",
            "........S....S..S.......",
            ".......S....S....S......",
            "........S...S...S.......",
            "........S.......S.......",
            "........................",
            "...........HH...........",
            "..........HHHH..........",
            ".....TTTTTTTTTTTTTT.....",
            "...MMMMMMMMMMMMMMMMMM...",
            "..MMMMMMMMMMMMMMMMMMMM..",
            "...NTNNNNNNNNNNNNNNPP...",
            ".HHNTNNNNNNNNNNNNNNPPHH.",
            ".HHNTNNNNNNNNNNNNNNPPHH.",
            "...SSSSFSSSFSSSFSSSSS...",
            "...NTNNNNNNNNNNNNNNPP...",
            "...NTNNNNNNNNNNNNNNPP...",
            "...NTNNNNNNNNNNNNNNPP...",
            "...NTNNNNNNNNNNNNNNPP...",
            "...NTNNNNNNNNNNNNNNPP...",
            "....PPPPPPPPPPPPPPPP....",
            ".......F..F..F..F.......",
            "........F..F..F.........",
            "....HHHHHHHHHHHHHHHH....",
        ],
        [
            ".............S..........",
            ".......S....S....S......",
            "........S....S..S.......",
            ".......S.....S...S......",
            ".......S.........S......",
            "........................",
            "...........HH...........",
            "..........HHHH..........",
            ".....TTTTTTTTTTTTTT.....",
            "...MMMMMMMMMMMMMMMMMM...",
            "..MMMMMMMMMMMMMMMMMMMM..",
            "...NTNNNNNNNNNNNNNNPP...",
            ".HHNTNNNNNNNNNNNNNNPPHH.",
            ".HHNTNNNNNNNNNNNNNNPPHH.",
            "...SSSSFSSSFSSSFSSSSS...",
            "...NTNNNNNNNNNNNNNNPP...",
            "...NTNNNNNNNNNNNNNNPP...",
            "...NTNNNNNNNNNNNNNNPP...",
            "...NTNNNNNNNNNNNNNNPP...",
            "...NTNNNNNNNNNNNNNNPP...",
            "....PPPPPPPPPPPPPPPP....",
            "........F..F..F..F......",
            ".......F..F..F..F.......",
            "....HHHHHHHHHHHHHHHH....",
        ],
    ],
    "unlitLogs": [
        [
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "....SVVVV......XXXXS....",
            "....SVVVVVV..XXXXXXS....",
            ".......VVVVXXXXXX.......",
            ".........XXXXXX.........",
            ".......XXXXXXVVVV.......",
            "....SXXXXXX..VVVVVVS....",
            "....SXXXX......VVVVS....",
            "...ZZZ.....ZZZ.....ZZZ..",
            "...ZZZ.ZZZ.ZZZ.ZZZ.ZZZ..",
            "........................",
            "........................",
        ],
    ],
    "cautionLamp": [
        [
            "...........TT...........",
            "..........T..T..........",
            "..........T..T..........",
            "...........TT...........",
            ".........MMMMMM.........",
            ".......MMMMMMMMMM.......",
            ".....NNNNNNNNNNNNNN.....",
            ".....MPPNPPPPPPNPPM.....",
            ".....MPPNPPPPPPNPPM.....",
            "...T.MPPNPPYYPMNPPM.....",
            ".....MPPN..YYPPNPPM.....",
            ".....MPPN..YYPPNPPM.....",
            ".....MPPN..YYPPNPPM.....",
            ".....MPPN...PPPNPPM.....",
            ".....MPPN..YY..NPPM.T...",
            ".....MPPNPPYYMPNPPM.....",
            ".....MPPNPPPPPPNPPM.....",
            ".....MPPNPPPPPPNPPM.....",
            ".....NNNNNNNNNNNNNN.....",
            ".......MMMMMMMMMM.......",
            "......TTTTTTTTTTTT......",
            "......PPPPPPPPPPPP......",
            "........................",
            "........................",
        ],
    ],
    "crescentLantern": [
        [
            "........................",
            "........................",
            ".....YY.................",
            "...YYY.....S.....G...S..",
            "..YYYY...........G......",
            "..YYY............G......",
            ".YYYY............G......",
            ".YYYY...........AAA.....",
            ".YYYY..........AAAAA....",
            ".YYYYY........AAAAAAA...",
            ".YYYYY........CFFCFFC...",
            ".YYYYYY.......CFYCYFC...",
            "..YAYYYY......CYYCYYC...",
            "..YYAYYYYYYYYYCYYCYYC...",
            "...YYAYYYYYYY.CFFCFFC...",
            ".....YAAAAY...CFFCFFC...",
            "..............CFFCFFC...",
            "..............AAAAAAA...",
            "...............AAAAA....",
            "................CCC.....",
            "...S.............A......",
            "........................",
            "..HHHHHHHHHHHHHHHHHHHH..",
            "........................",
        ],
        [
            "........................",
            "........................",
            ".....YY.....S...........",
            "...YYY...........G......",
            "..YYYY...........G......",
            "..YYY............G......",
            ".YYYY............G......",
            ".YYYY...........AAA.....",
            ".YYYY..........AAAAA....",
            ".YYYYY........AAAAAAA...",
            ".YYYYY........CFBCBFC...",
            ".YYYYYY.......CYYCYYC...",
            "..YAYYYY......CYYCYYC.S.",
            "..YYAYYYYYYYYYCYYCYYC...",
            "...YYAYYYYYYY.CFYCYFC...",
            ".....YAAAAY...CFFCFFC...",
            "..............CFFCFFC...",
            "..............AAAAAAA...",
            "...............AAAAA....",
            ".....S..........CCC.....",
            ".................A......",
            "........................",
            "..HHHHHHHHHHHHHHHHHHHH..",
            "........................",
        ],
    ],
    "brothBowl": [
        [
            "........................",
            ".............S..........",
            "........S...S...........",
            ".........S..S....S......",
            ".........S...S..S.......",
            "........S....S..S.......",
            "........S........S......",
            "........................",
            "........................",
            "...SSSSSSSSSSSSSSSSSS...",
            "..SSBBBYYBBBBBYBIBBBSS..",
            "..SAAAIAAAAIAAAYAAAAAS..",
            "..FFFFFFFFFFFFFFFFFFEE..",
            "..FFFFFFFFFFFFFFFFFFEE..",
            "...SSSSSSSSSSSSSSSSAA...",
            "...FFFFFFFFFFFFFFFFEE...",
            "....FFFFFFFFFFFFFFEE....",
            ".....FFFFFFFFFFFFEE.....",
            ".......FFFFFFFFEE.......",
            "........EEEEEEEE........",
            ".......EEEEEEEEEE.......",
            "........................",
            "...HHHHHHHHHHHHHHHHHH...",
            "........................",
        ],
        [
            "........................",
            ".........S..S...........",
            "........S....S..S.......",
            "........S....S...S......",
            ".........S..S....S......",
            ".........S..S...S.......",
            "........................",
            "........................",
            "........................",
            "...SSSSSSSSSSSSSSSSSS...",
            "..SSBBBYYBBBBBYBIBBBSS..",
            "..SAAAIAAAAIAAAYAAAAAS..",
            "..FFFFFFFFFFFFFFFFFFEE..",
            "..FFFFFFFFFFFFFFFFFFEE..",
            "...SSSSSSSSSSSSSSSSAA...",
            "...FFFFFFFFFFFFFFFFEE...",
            "....FFFFFFFFFFFFFFEE....",
            ".....FFFFFFFFFFFFEE.....",
            ".......FFFFFFFFEE.......",
            "........EEEEEEEE........",
            ".......EEEEEEEEEE.......",
            "........................",
            "...HHHHHHHHHHHHHHHHHH...",
            "........................",
        ],
    ],
    "boiledEgg": [
        [
            "........................",
            "........................",
            "........................",
            "........................",
            "..............SSSS......",
            ".............WWWWSS.....",
            "......SSSSSSSWWWWWSS....",
            ".....SWWWWWWSWWWWWSS....",
            "....SWWWWWWWWSWWWWWS....",
            "....SWWWWWWWWSWWWWWSS...",
            "...SWWWWWWWWWWSWWWWSS...",
            "...SWWWYYYAWWWSWWWWSS...",
            "...SWWYBBYYAWWSWWWSS....",
            "...SWWYBYYYAWWSWWWSS....",
            "...SWWYYYYYAWWSWWSSS....",
            "...SWWAYYYAAWWSSSSS.....",
            "....SWWAAAAWWSSSSS......",
            "....SWWWWWWWWS..........",
            ".....SWWWWWWS...........",
            "......SSSSSS............",
            "........................",
            "..GGGGGGGGGGGGGGGGGGGG..",
            "....HHHHHHHHHHHHHHHH....",
            "........................",
        ],
    ],
    "waterGlass": [
        [
            "........................",
            "........................",
            "........................",
            "......MMMMMMMMMMMM......",
            "......M..........M......",
            "......M.R........M......",
            "......M.R........M......",
            "......M.R........M......",
            "......M..........M......",
            ".......KKKKKKKKKK.......",
            ".......MLLLLLLLLM.......",
            ".......MKLLLLLLLM.......",
            ".......MKLLLLLLLM.......",
            ".......MKLLLRLLLM.......",
            ".......MKLLLLLLLM.......",
            "........MLLLLLLM........",
            "........MLLLLRLM........",
            "........MKLLLLLM........",
            "........MKLRLLLM........",
            "........MLLLLLLM........",
            "........MLLLLLLM........",
            "........MMMMMMMM........",
            "....HHHHHHHHHHHHHHHH....",
            "........................",
        ],
    ],
    "breadLoaf": [
        [
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "..........CCCC..........",
            "......CCAAAAAAAACC......",
            "....CAABAAAABAAAABCC....",
            "...CAAABSAAABSAAABSAC...",
            "..CAABBSAAABSAAABSAACC..",
            "..AAABBSAAABSAAABSAAAC..",
            ".CAABASAAAASAAAASAAAACC.",
            ".CAABAAAAAAAAAAAAAAAACC.",
            "..CAAAAAAAAAAAAAAAAAAC..",
            "..CAAAAAAAAAAAAAAAAAAC..",
            "..CAAAAAAAAAAAAAAAAAAC..",
            "..CAAAAAAAAAAAAAAAAAAC..",
            "..CCCCCCCCCCCCCCCCCCCC..",
            "..CCCCCCCCCCCCCCCCCCCC..",
            "...DDDDDDDDDDDDDDDDDD...",
            "........................",
            ".HHHHHHHHHHHHHHHHHHHHHH.",
            "........................",
        ],
    ],
    "appleAndHoney": [
        [
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "........................",
            "..........III.CCCCCCCC..",
            "........DIII..DDDDDDDD..",
            ".......D.I.....MMMMMM...",
            "....JJJDJJJ..MAAAAAAAAC.",
            "...JJJJDJJJJ.MAYAAAAAAC.",
            "..JJBJJJJJJJJMAYAAAAAAC.",
            ".JJBBJJJJJJJJJAYAAAAAAC.",
            ".JJBJJJJJJJJJJASSSSSSAC.",
            ".JJJJJJJJJJEJJASSAASSAC.",
            ".JJJJJJJJJJEEJASAAAASAC.",
            ".JJJJJJJJJJEEJASSSSSSAC.",
            "..JJJJJJJJEEEMAYAAAAAAC.",
            "...JJJJJJEEE.MAAAAAAAAC.",
            "....JJEEEEE..MAAAAAAAAC.",
            "..............CCCCCCCC..",
            ".HHHHHHHHHHHHHHHHHHHHHH.",
            "........................",
        ],
    ],
    "dates": [
        [
            "........................",
            "........................",
            "........................",
            "..............III.......",
            ".............IIIII......",
            ".............III........",
            "............D...........",
            ".........DDDDDD.........",
            "........DCCCCCCD........",
            ".......DCAACCDCCD.......",
            ".......DCACCDCCCD.......",
            "........DCCCCCCD........",
            "....DDDDDDDDDDDDDDDD....",
            "...DCCCCCCDDDCCCCCCD....",
            "..DCAACCDCCDDAACCDCCD...",
            "..DCACCDCCCDDACCDCCCD...",
            "..DCCCCCCCCDDCCCCCCCD...",
            "...DCCCCCCDDDDCCCCCD....",
            ".SSSSSSSSSSSSSSSSSSSSSS.",
            "..AAAAAAAAAAAAAAAAAAAA..",
            ".....CCCCCCCCCCCCCC.....",
            "........................",
            "...HHHHHHHHHHHHHHHHHH...",
            "........................",
        ],
    ],
    "forkAndSpoon": [
        [
            "........................",
            "................MM......",
            "....M.M.M.M....MMMM.....",
            "....M.M.M.M...MWWWMM....",
            "....M.M.M.M...MWWWWM....",
            "....M.M.M.M..MWWWWWMM...",
            "....M.M.M.M..MWWWWWMM...",
            "....M.M.M.M..MWWWWWMM...",
            "....MMMMMMM..MWWWWWMM...",
            "....MMMMMMM...MWWWMM....",
            ".....MMMMM....MMWMMM....",
            "......TTT......MMMM.....",
            "......MMT.......MM......",
            "......MMT.......MMT.....",
            "......MMT.......MMT.....",
            "......MMT.......MMT.....",
            "......MMT.......MMT.....",
            "......MMT.......MMT.....",
            "......MMT.......MMT.....",
            "......MMT.......MMT.....",
            "......MMT.......MMT.....",
            "......TTT.......TTT.....",
            "........................",
            "........................",
        ],
    ],
    "saltShaker": [
        [
            "........................",
            "........................",
            ".....W..................",
            "........W.........W.....",
            "...W....................",
            "........................",
            ".........MMHMHM.....W...",
            "........MMHMHMHM........",
            "....W..MMMMMMMMMM.......",
            ".......TTTTTTTTTT.......",
            ".......SWWWWWWWMM.......",
            "..W....SWWWWWWWMM.......",
            "......SWWWWWWWWWMM......",
            "......SFFFFBBFFFFM......",
            "......SFFFBWWBFFFM......",
            "......SFFFBWWBFFFM......",
            "......SFFFFBBFFFFM......",
            "......SWWWWWWWWWMM......",
            "......SWWWWWWWWWMM......",
            "......SWWWWWWWWWMM......",
            ".......MMMMMMMMMM.......",
            "........................",
            "....HHHHHHHHHHHHHHHH....",
            "........................",
        ],
        [
            "........................",
            ".......W................",
            "........................",
            "....W...................",
            "......W............W....",
            "........................",
            ".........MMHMHM.........",
            "........MMHMHMHM........",
            ".......MMMMMMMMMM...W...",
            "...W...TTTTTTTTTT.......",
            ".......SWWWWWWWMM.......",
            ".......SWWWWWWWMM.......",
            "......SWWWWWWWWWMM......",
            "...W..SFFFFBBFFFFM......",
            "......SFFFBWWBFFFM......",
            "......SFFFBWWBFFFM......",
            "......SFFFFBBFFFFM......",
            "......SWWWWWWWWWMM......",
            "......SWWWWWWWWWMM......",
            "......SWWWWWWWWWMM......",
            ".......MMMMMMMMMM.......",
            "........................",
            "....HHHHHHHHHHHHHHHH....",
            "........................",
        ],
    ],
    "twoCandles": [
        [
            "........................",
            "........................",
            "........F...............",
            ".......F........F.......",
            "......FFF......FF.......",
            "......FYF......FYF......",
            "......FYF......FYF......",
            ".......F........F.......",
            ".......H........H.......",
            "......WWS......WWS......",
            "......WWS......WWS......",
            "......WWS......WWS......",
            "......SWS......SWS......",
            "......WWS......WWS......",
            "......WWS......WWS......",
            "......WWS......WWS......",
            "......WWS......WWS......",
            ".....AAAAA....AAAAA.....",
            "......CCC......CCC......",
            ".......A........A.......",
            ".....AAAAA....AAAAA.....",
            "....CCCCCCC..CCCCCCC....",
            ".HHHHHHHHHHHHHHHHHHHHHH.",
            "........................",
        ],
        [
            "........................",
            "........................",
            ".................F......",
            ".......F........F.......",
            "......FF.......FFF......",
            "......FYF......FYF......",
            "......FYF......FYF......",
            ".......F........F.......",
            ".......H........H.......",
            "......WWS......WWS......",
            "......WWS......WWS......",
            "......WWS......WWS......",
            "......SWS......SWS......",
            "......WWS......WWS......",
            "......WWS......WWS......",
            "......WWS......WWS......",
            "......WWS......WWS......",
            ".....AAAAA....AAAAA.....",
            "......CCC......CCC......",
            ".......A........A.......",
            ".....AAAAA....AAAAA.....",
            "....CCCCCCC..CCCCCCC....",
            ".HHHHHHHHHHHHHHHHHHHHHH.",
            "........................",
        ],
    ],
    "sunrise": [
        [
            "........................",
            "...........SS...........",
            "..........SSSS..........",
            ".........SSSSSS.........",
            "...........SS...........",
            "...........SS...........",
            "........................",
            "....B...B......B...B....",
            ".....B............B.....",
            ".........AAAAAA.........",
            ".......AAYYYYYYAA.......",
            ".......AYYYYYYYYA.......",
            "......AYYYYYYYYYYA......",
            "..BB..AYYYYYYYYYYA..BB..",
            "......AYYYYYYYYYYA......",
            "......AYYYYYYYYYYA......",
            ".SSSSSSSSSSSSSSSSSSSSSS.",
            "........................",
            "...LLLLLLLYYLLLLLLLLL...",
            "........................",
            "......LLLLLLYY.LLLLL....",
            "........................",
            ".........LLLLLL.........",
            "........................",
        ],
        [
            "........................",
            "...........SS...........",
            "..........SSSS..........",
            ".........SSSSSS.........",
            "...........SS...........",
            "...........SS...........",
            "...B...B........B...B...",
            "....B..............B....",
            "........................",
            ".........AAAAAA.........",
            ".......AAYYYYYYAA.......",
            ".......AYYYYYYYYA.......",
            "......AYYYYYYYYYYA......",
            ".BB...AYYYYYYYYYYA...BB.",
            "......AYYYYYYYYYYA......",
            "......AYYYYYYYYYYA......",
            ".SSSSSSSSSSSSSSSSSSSSSS.",
            "........................",
            "...LLLLLLLYYLLLLLLLLL...",
            "........................",
            ".......LLLLLYY..LLLLL...",
            "........................",
            ".........LLLLLL.........",
            "........................",
        ],
    ],
    "sunset": [
        [
            "........................",
            "...........SS...........",
            "...........SS...........",
            ".........SSSSSS.........",
            "..........SSSS..........",
            "...........SS...........",
            "...EEEE.................",
            "........................",
            "................EEEEE...",
            "........................",
            "........................",
            ".........EEEEEE.........",
            ".......EEFFFFFFEE.......",
            ".......EFFFFFFFFE.......",
            "......EFFFFFFFFFFE......",
            "......EFFFFFFFFFFE......",
            ".AAAAAAAAAAAAAAAAAAAAAA.",
            "........................",
            "...UUUUUUUFFUUUUUUUUU...",
            "........................",
            "......UUUUUUFF.UUUUU....",
            "........................",
            ".........UUUUUU.........",
            "........................",
        ],
        [
            "........................",
            "...........SS...........",
            "...........SS...........",
            ".........SSSSSS.........",
            "..........SSSS..........",
            "...........SS...........",
            "....EEEE................",
            "........................",
            "...............EEEEE....",
            "........................",
            "........................",
            ".........EEEEEE.........",
            ".......EEFFFFFFEE.......",
            ".......EFFFFFFFFE.......",
            "......EFFFFFFFFFFE......",
            "......EFFFFFFFFFFE......",
            ".AAAAAAAAAAAAAAAAAAAAAA.",
            "........................",
            "...UUUUUUUFFUUUUUUUUU...",
            "........................",
            ".......UUUUUFF..UUUUU...",
            "........................",
            ".........UUUUUU.........",
            "........................",
        ],
    ],
    "nightStars": [
        [
            "........................",
            "........................",
            ".............T..........",
            "......Y..............T..",
            "......Y.................",
            "....YYWYY...............",
            "......Y..........Y......",
            "......Y..........Y......",
            ".................Y......",
            "..............YYYWYYY...",
            ".................Y......",
            "..T..............Y......",
            "............T....Y......",
            "........................",
            "........S...............",
            ".......SWS..............",
            "........S...............",
            ".....................T..",
            "...T....................",
            "....P..........T........",
            "...PPP...........PPPP...",
            ".PPPPPPPPPPPPPPPPPPPPPP.",
            "PPPPPPPPPPPPPPPPPPPPPPPP",
            "........................",
        ],
        [
            "........................",
            "........................",
            "........................",
            "............T...........",
            "......Y.............T...",
            ".....YWY................",
            "......Y.................",
            ".................Y......",
            ".................Y......",
            "...............YYWYY....",
            "...T.............Y......",
            "...........T.....Y......",
            "........................",
            "........S...............",
            "........S...............",
            "......SSWSS.............",
            "........S.............T.",
            "........S...............",
            "..............T.........",
            "....P...................",
            "...PPP...........PPPP...",
            ".PPPPPPPPPPPPPPPPPPPPPP.",
            "PPPPPPPPPPPPPPPPPPPPPPPP",
            "........................",
        ],
    ],
}

SPRITES = {name: [fn(0), fn(1)] for name, fn in
           [("fed", fed), ("settling", settling), ("fatBurn", fat_burn),
            ("ketosis", ketosis), ("deep", deep)]}
SPRITES["idle"] = [idle(0)]
SPRITES.update(FIGMA)
BUDDY = [buddy(i) for i in range(6)]

def swift_source():
    q = lambda frame: "[\n" + "".join(f'            "{row}",\n' for row in frame) + "        ]"
    out = ["// Generated by design/sprites.py. Edit that file, then run it again.", "",
           "enum SpriteData {", "    static let palette: [Character: UInt32] = ["]
    out += [f'        "{k}": 0x{v[1:]},' for k, v in PALETTE.items()]
    out += ["    ]", ""]
    for name, frames in SPRITES.items():
        out.append(f"    static let {name}: [[String]] = [")
        out += [f"        {q(f)}," for f in frames]
        out += ["    ]", ""]
    out.append("    static let buddy: [[String]] = [")
    out += [f"        {q(f)}," for f in BUDDY]
    out += ["    ]", "}", ""]
    return "\n".join(out)

def write_icon(path):
    from PIL import Image, ImageDraw
    size, cell = 1024, 34
    img = Image.new("RGB", (size, size), "#1F1C1A")
    draw = ImageDraw.Draw(img)
    pad = (size - cell * 24) // 2
    for y, row in enumerate(SPRITES["fatBurn"][0]):
        for x, c in enumerate(row):
            if c != ".":
                draw.rectangle([pad + x*cell, pad + y*cell, pad + x*cell + cell - 1, pad + y*cell + cell - 1], fill=PALETTE[c])
    img.save(path)

if __name__ == "__main__":
    root = pathlib.Path(__file__).resolve().parent.parent
    (root / "design/sprites.json").write_text(json.dumps({"palette": PALETTE, "sprites": SPRITES, "buddy": BUDDY}, indent=1))
    (root / "Shared/UI/SpriteData.swift").write_text(swift_source())
    write_icon(root / "App/Assets.xcassets/AppIcon.appiconset/icon.png")
