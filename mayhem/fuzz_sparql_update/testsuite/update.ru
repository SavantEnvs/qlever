PREFIX ex: <http://example.org/>
INSERT DATA { ex:a ex:b "c" . GRAPH ex:g { ex:a ex:b _:x } } ;
DELETE { ?s ex:b ?o } INSERT { ?s ex:c ?o } WHERE { ?s ex:b ?o } ;
CLEAR GRAPH ex:g
