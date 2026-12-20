#!/usr/bin/env python3
"""Draws Veonar's own artwork: the default wallpaper and the logo.

    python3 theme/draw.py        (needs python-pillow)

Writes theme/wallpapers/default.png, theme/logo/veonar.{svg,png} and
theme/logo/boot-splash.png (the live ISO's BIOS boot menu).
"""
from pathlib import Path
from PIL import Image

rgb=lambda h:tuple(int(h[i:i+2],16) for i in (0,2,4))

# ---- wallpaper: the name on six flat keys, 11 x 11 pixels each, 3 apart ----
KEYS=[('V','98971a'),('E','d79921'),('O','d65d0e'),('N','b16286'),('A','458588'),('R','689d6a')]
FONT={'V':['#...#','#...#','#...#','.#.#.','..#..'],'E':['#####','#....','####.','#....','#####'],
      'O':['.###.','#...#','#...#','#...#','.###.'],'N':['#...#','##..#','#.#.#','#..##','#...#'],
      'A':['.###.','#...#','#####','#...#','#...#'],'R':['####.','#...#','####.','#..#.','#...#']}

def wallpaper(path,width=3840,height=2160,cell=18):
    im=Image.new('RGB',(width,height),rgb('282828')); key,gap=11,3
    left=(width-(len(KEYS)*(key+gap)-gap)*cell)//2; top=(height-key*cell)//2
    for i,(letter,color) in enumerate(KEYS):
        for y in range(key):
            for x in range(key):
                if x in (0,key-1) and y in (0,key-1): continue      # rounded corners
                ink=3<=x<8 and 3<=y<8 and FONT[letter][y-3][x-3]=='#'
                px,py=left+(i*(key+gap)+x)*cell,top+y*cell
                im.paste(rgb('1d2021' if ink else color),(px,py,px+cell,py+cell))
    im.save(path,optimize=True)

# ---- logo: a V carved into a stone block, 23 x 23 pixels ----
def logo():
    n,stone={},23
    for y in range(stone):
        for x in range(stone):
            c='504945'
            if y==0 or x==0: c='665c54'                 # light from the top left
            elif y==stone-1 or x==stone-1: c='3c3836'
            elif (x*7+y*13)%29==0 and 1<x<stone-2 and 1<y<stone-2: c='665c54'
            n[x,y]=c
    def carved(x,y):
        left=3+round((y-4)/14*7); right=min(left+4,12)
        return 4<=y<=18 and (left<=x<right or left<=stone-1-x<right)
    for x,y in list(n):
        if carved(x,y): n[x,y]='b8bb26' if carved(x,y-1) and carved(x-1,y) else '98971a'   # edge in shadow
    return n,stone

def save_logo(folder):
    p,n=logo(); folder.mkdir(exist_ok=True)
    im=Image.new('RGB',(n,n))
    for xy,c in p.items(): im.putpixel(xy,rgb(c))
    im.resize((n*40,n*40),Image.NEAREST).save(folder/'veonar.png',optimize=True)
    out=[f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {n} {n}" shape-rendering="crispEdges"><title>Veonar</title>']
    for y in range(n):
        x=0
        while x<n:
            e=x
            while e<n and p[e,y]==p[x,y]: e+=1
            out.append(f'<path fill="#{p[x,y]}" d="M{x} {y}h{e-x}v1h-{e-x}z"/>'); x=e
    (folder/'veonar.svg').write_text('\n'.join(out+['</svg>','']))

def boot_splash(path):
    big=Image.new('RGB',(640,480),rgb('282828')); p,n=logo(); cell=4
    for (x,y),c in p.items():
        px,py=(640-n*cell)//2+x*cell,28+y*cell
        big.paste(rgb(c),(px,py,px+cell,py+cell))
    big.save(path,optimize=True)

if __name__=='__main__':
    here=Path(__file__).resolve().parent
    save_logo(here/'logo')
    boot_splash(here/'logo/boot-splash.png')
    wallpaper(here/'wallpapers/default.png')
