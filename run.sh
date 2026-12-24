# datahub ingestion: --java 25 --python 3.11 --shards 4; T/I/F name the current PR's files
T=tests/unit/test_feast_source.py; I=tests/integration/feast; F=src/datahub/ingestion/source/feast.py; E=feast
MD=metadata-ingestion/docs/sources/feast/README.md
if [ $SHARDS = 4 ] && [ $SHARD = 3 ]; then npx -y prettier@$(node -p "require('./datahub-web-react/package.json').devDependencies.prettier.replace(/[^0-9.]/g,'')") --check $MD; exit; fi
./metadata-ingestion/scripts/install_deps.sh > /tmp/d.log 2>&1 || tail -20 /tmp/d.log
for i in 1 2 3; do ./gradlew --console=plain :metadata-ingestion:codegen > /tmp/g.log 2>&1 && break; tail -15 /tmp/g.log; [ $i = 3 ] && exit 1; sleep $((i*40)); done
cd metadata-ingestion; source venv/bin/activate
uv pip install -q --constraint constraints.txt -e '.[dev]'
if [ $SHARD = 2 ]; then ruff check $F $T; ruff format --check $F $T; mypy $F $T; exit; fi
if [ $SHARD = 1 ]; then git checkout -q HEAD~1 -- $F 2>/dev/null || { git fetch -q --depth 2 origin $(git rev-parse HEAD); git checkout -q HEAD~1 -- $F; }; echo "OLD CODE, new tests must fail"; fi
python -m pytest $T $I -q --no-cov -p no:cacheprovider 2>&1 | grep -vE "^(DEBUG|INFO)" | tail -40
