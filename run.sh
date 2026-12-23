SHARD=2
# datahub: --java 25 --python 3.11 --shards 6; T_* below name the tests of the current PR
G="./gradlew --console=plain --max-workers=4 -Dorg.gradle.jvmargs=-Xmx5g"
run() { "$@" > /tmp/g.log 2>&1 && echo "GRADLE OK: ${*: -4}" || { echo "GRADLE FAIL: ${*: -4}"; grep -E "error:|FAILED|What went wrong|Exception:|expected" /tmp/g.log | grep -v "^> Task.*\(SKIPPED\|UP-TO\)" | sed -n 1,40p; tail -15 /tmp/g.log; }
  python3 - <<'P'
import glob,xml.etree.ElementTree as E
t=f=s=0
for p in glob.glob('**/build/test-results/test/*.xml',recursive=True):
    r=E.parse(p).getroot(); t+=int(r.get('tests'));s+=int(r.get('skipped',0));k=int(r.get('failures'))+int(r.get('errors'));f+=k
    for c in r.iter('testcase'):
        if c.find('failure') is not None or c.find('error') is not None: print('  FAILED',c.get('classname'),c.get('name'),((c.find('failure') if c.find('failure') is not None else c.find('error')).get('message') or '')[:200].replace('\n',' '))
print('TESTS',t,'failed',f,'skipped',s)
P
}
case $SHARD in
0) run $G :metadata-service:factories:test --tests '*telemetry*' ;;
1) run $G :metadata-service:factories:test ;;
2) git checkout -q HEAD~1 -- metadata-service/factories/src/main metadata-service/auth-impl/src/main; run $G :metadata-service:factories:test --tests '*TrackingServiceFactory*' ;;
3) run $G :datahub-frontend:test ;;
4) run $G :metadata-service:auth-impl:test :metadata-service:openapi-servlet:test --tests '*rack*' --continue ;;
5) run $G :metadata-service:factories:spotlessCheck :metadata-service:auth-impl:spotlessCheck :datahub-frontend:spotlessCheck ;;
esac
