'A day in half a minute: the sky, the sun, the moon, stars and clouds.
OPTION _EXPLICIT
'$INCLUDE:'photon.bi'
DIM AS LONG playing, k, speed

SCREEN _NEWIMAGE(1000, 600, 32)
_TITLE "Photon: sky"
_GLRENDER _BEHIND

ph.mode = PH_SKY
ph.hour = 6.5
ph.pitch = 22: ph.yaw = 90
playing = -1: speed = 1

DO
    k = _KEYHIT
    SELECT CASE k
        CASE 32: playing = NOT playing
        CASE ASC("c"), ASC("C"): ph.clouds = NOT ph.clouds
        CASE ASC("+"), ASC("="): ph.cloudCover = _MIN(ph.cloudCover + .1, 1)
        CASE ASC("-"): ph.cloudCover = _MAX(ph.cloudCover - .1, 0)
        CASE ASC("n"), ASC("N"): ph.season = (ph.season + 1) MOD 4
    END SELECT
    IF playing THEN ph.hour = ph.hour + 24 / 40 / 60
    IF ph.hour >= 24 THEN ph.hour = ph.hour - 24
    phFly 20

    CLS , 0
    _PRINTMODE _KEEPBACKGROUND
    PRINT USING "##:##  sun ###.# degrees  clouds ###%"; INT(ph.hour); INT((ph.hour - INT(ph.hour)) * 60); ph.sunHeight; ph.cloudCover * 100
    PRINT "Space: stop time   C: clouds on and off   + -: more, fewer   N: season   Arrows: look around"
    _DISPLAY
LOOP WHILE phRunning
SYSTEM

SUB _GL
    phDraw
END SUB

'$INCLUDE:'photon.bm'
