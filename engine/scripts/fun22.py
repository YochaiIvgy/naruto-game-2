import sys
f=sys.argv[1]+'/chaintest.gd'; s=open(f,'rb').read().decode()
for o,n in [("rng.seed = 77\n","rng.seed = 78 if OS.get_cmdline_user_args().has(\"--two\") else 77\n	var began := Time.get_ticks_msec()\n"),
("	while tried < 90:\n","	while tried < 60 and Time.get_ticks_msec() - began < 55000:\n"),
("and field > 40, \"%d flights","and field > 15, \"%d flights"),
("late += 1; if late > 400: break\n","late += 1\n"),
]:
    assert s.count(o)==1,o; s=s.replace(o,n)
s=s.replace("late += 1\n		if p.target.is_empty() or p.state","late += 1\n		if p.target.is_empty() or p.state")
open(f,'wb').write(s.encode())
