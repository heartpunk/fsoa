#!/usr/bin/env python3
"""Validate the export envelope and compare paired per-edge DAG metrics.

Counts sum distinct serialized nodes per edge, not distinct nodes across a model.
This checks the export format, not semantic equivalence or codec correctness.
"""
import collections
import gzip
import json
import pathlib
import sys


def metrics(dag, roots_expected):
    nodes = dag['nodes']
    roots = dag['roots']
    assert dag['encoding'] == 'typed-expr-roots-dag-v1'
    assert len(roots) == roots_expected
    assert all(isinstance(root, int) and 0 <= root < len(nodes) for root in roots)
    count = collections.Counter(nodes=len(nodes))
    for i, node in enumerate(nodes):
        assert all(isinstance(arg, int) and 0 <= arg < i for arg in node.get('args', []))
        if node['op'] in ('select', 'store'):
            address = nodes[node['args'][1]]
            kind = 'literal' if address['op'] == 'bv_lit' else 'dynamic'
            count[f"{node['op']}_{kind}_address"] += 1
    count['literal_update_roots'] = sum(nodes[r]['op'] in ('bv_lit', 'bool_lit') for r in roots[1:])
    return count


def analyze(path):
    contexts = {}
    opener = gzip.open if path.suffix == ".gz" else open
    with opener(path, "rt") as stream:
        meta = json.loads(next(stream))
        assert meta['schema'] == 'fild-utem-residual-v1'
        assert len(meta['state']) == 92 and len(meta['input']) == 2
        assert len(meta['source_state']) == 91
        assert len(meta['contexts']) == meta['budget'] + 2
        for context in meta['contexts']:
            for fact in context['facts']:
                metrics(fact, 2)
        metrics(meta['entry'], 92)
        for line in stream:
            edge = json.loads(line)
            assert edge['kind'] == 'edge'
            source, target = edge['source_context'], edge['target_context']
            assert 0 <= source < meta['budget'] + 2 and 0 <= target < meta['budget'] + 2
            row = contexts.setdefault(source, {'edges': 0, 'fallback_targets': 0,
                'origin': collections.Counter(), 'residual': collections.Counter()})
            row['edges'] += 1
            row['fallback_targets'] += target == 0
            row['origin'].update(metrics(edge['origin_payload'], 92))
            row['residual'].update(metrics(edge['payload'], 93))
    return {'file': str(path), 'budget': meta['budget'], 'profile': meta['profile'],
            'contexts': contexts, 'note': 'paired per-edge DAG counts; residual includes tag guard/update'}


if __name__ == '__main__':
    print(json.dumps([analyze(pathlib.Path(arg)) for arg in sys.argv[1:]], indent=2))
