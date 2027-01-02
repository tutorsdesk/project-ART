import sys
lines=[l.rstrip() for l in open(sys.argv[1],encoding='utf-8',errors='replace') if l.strip()]
for n,line in enumerate(lines[:60]):
    print('::error title=diag%d::%s' % (n, line.replace('%','%25').encode('ascii','backslashreplace').decode()))
