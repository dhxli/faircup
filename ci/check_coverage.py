import sys

path = sys.argv[1]
limit = float(sys.argv[2])

total = 0
hit = 0
current = ""

for line in open(path):
    line = line.strip()
    if line.startswith("SF:"):
        current = line[3:]
    elif line.startswith("LF:") and current.startswith("src/"):
        total += int(line[3:])
    elif line.startswith("LH:") and current.startswith("src/"):
        hit += int(line[3:])

if total == 0:
    print("no coverage data for src/")
    sys.exit(1)

percent = hit * 100 / total
print("coverage: %.2f%% (limit %.0f%%)" % (percent, limit))

if percent < limit:
    print("coverage is too low")
    sys.exit(1)
