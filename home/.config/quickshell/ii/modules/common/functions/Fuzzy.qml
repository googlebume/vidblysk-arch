pragma Singleton
import Quickshell
import "fuzzysort.js" as FuzzySort
import "levendist.js" as Levendist

/**
 * Wrapper for FuzzySort to play nicely with Quickshell's imports
 */

Singleton {
    function go(...args) {
        return FuzzySort.go(...args)
    }

    function prepare(...args) {
        return FuzzySort.prepare(...args)
    }

    // Strings that fit the query, best first
    function strings(query: string, list: var, forgiveTypos: bool): var {
        if (forgiveTypos) return Levendist.search(list, query);
        return FuzzySort.go(query, list.map(text => ({ name: FuzzySort.prepare(text) })), {
            all: true,
            key: "name"
        }).map(result => result.target);
    }
}

