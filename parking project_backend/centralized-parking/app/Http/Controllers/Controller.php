<?php

namespace App\Http\Controllers;

use Illuminate\Database\Eloquent\Builder;
use Illuminate\Http\Request;

abstract class Controller
{
    /**
     * Return every row (the original behaviour) unless the client sends
     * ?per_page=N, in which case return one page plus "total" and "has_more".
     *
     * @return array{0: \Illuminate\Support\Collection, 1: array}
     */
    protected function paginateIfRequested(Request $request, Builder $query): array
    {
        if (! $request->filled('per_page')) {
            return [$query->get(), []];
        }

        $perPage = min(max((int) $request->query('per_page'), 1), 100);
        $page = max((int) $request->query('page', 1), 1);
        $total = (clone $query)->toBase()->getCountForPagination();

        // The id tie-breaker keeps pages stable when timestamps are equal
        $items = $query->orderByDesc($query->getModel()->getQualifiedKeyName())
            ->forPage($page, $perPage)
            ->get();

        return [$items, ['total' => $total, 'has_more' => $page * $perPage < $total]];
    }
}
