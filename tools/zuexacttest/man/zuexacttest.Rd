\name{zuexacttest}
\alias{zuexacttest}
\alias{ct_info}
\alias{ct_sum}
\alias{ct_dot}
\alias{ct_diff}
\alias{ct_mean}
\alias{ct_round_acc}
\alias{ct_sum_parts}
\alias{ct_add_acc}
\alias{ct_acc_bytes}
\title{Fixture Consumer of the zuexact C Interface}
\description{
Each function calls the registered 'zuexact' C table from C:
\code{ct_info()} returns the table's struct size and accumulator size;
\code{ct_sum()}, \code{ct_dot()} and \code{ct_mean()} sum, take dot products
and means; \code{ct_diff()} subtracts two sums by negating and merging;
\code{ct_round_acc()} rounds the bytes of an \code{xsum_acc};
\code{ct_sum_parts()} sums interleaved slices in separate accumulators and
merges them; \code{ct_add_acc()} adds to the bytes of an \code{xsum_acc}
through the table and returns the new bytes; \code{ct_acc_bytes()} builds an
\code{xsum_acc} in C.
}
\usage{
ct_info()
ct_sum(x)
ct_dot(x, y)
ct_diff(x, y)
ct_mean(x)
ct_round_acc(acc)
ct_sum_parts(x, parts)
ct_add_acc(acc, x, one = FALSE)
ct_acc_bytes(x, one = TRUE)
}
\arguments{
\item{x, y}{Numeric vectors.}
\item{acc}{An accumulator from \code{zuexact::xsum_acc()}.}
\item{parts}{Number of partial accumulators, 1 to 64.}
\item{one}{\code{TRUE} to add one value at a time (\code{add1}),
\code{FALSE} for \code{addv}.}
}
\value{A double vector; an \code{xsum_acc} from \code{ct_add_acc()} and
\code{ct_acc_bytes()}.}
\examples{
ct_sum(c(1e20, 1, -1e20))
}
