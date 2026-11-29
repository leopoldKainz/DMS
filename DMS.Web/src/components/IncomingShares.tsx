import { useEffect, useState } from 'react'
import {
  acceptShareRequest,
  declineShareRequest,
  listIncomingShares,
  type ShareRequestDto,
} from '../api/shares'

interface Props {
  onAccepted: () => void
  className?: string
}

export default function IncomingShares({ onAccepted, className = '' }: Props) {
  const [requests, setRequests] = useState<ShareRequestDto[]>([])
  const [error, setError] = useState<string | null>(null)
  const [busyId, setBusyId] = useState<string | null>(null)

  useEffect(() => {
    const controller = new AbortController()
    listIncomingShares(controller.signal)
      .then(setRequests)
      .catch(() => {})
    return () => controller.abort()
  }, [])

  function answer(request: ShareRequestDto, accept: boolean) {
    setBusyId(request.id)
    setError(null)
    const action = accept ? acceptShareRequest(request.id) : declineShareRequest(request.id)
    action
      .then(() => {
        setRequests((current) => current.filter((r) => r.id !== request.id))
        if (accept) onAccepted()
      })
      .catch((e: Error) => setError(e.message))
      .finally(() => setBusyId(null))
  }

  if (requests.length === 0 && !error) return null

  return (
    <section
      aria-label="Freigabe-Anfragen"
      className={`rounded-[6px] border border-linie bg-papier px-4 py-3 ${className}`}
    >
      <h2 className="text-[15px] font-medium">Anfragen an dich</h2>
      <ul className="mt-1 text-[15px]">
        {requests.map((request) => (
          <li
            key={request.id}
            className="flex flex-wrap items-center justify-between gap-x-4 gap-y-2 border-t border-linie py-2.5 first:border-t-0"
          >
            <span className="min-w-0 break-words">
              <span className="font-medium">{request.ownerUsername ?? 'Jemand'}</span> möchte „
              {request.documentName ?? 'ein Dokument'}“ mit dir teilen.
            </span>
            <span className="flex shrink-0 items-center gap-3">
              <button
                type="button"
                disabled={busyId === request.id}
                onClick={() => answer(request, true)}
                className="rounded-[4px] bg-mappe px-3 py-1.5 font-medium text-white hover:brightness-110 disabled:opacity-50"
              >
                Annehmen
              </button>
              <button
                type="button"
                disabled={busyId === request.id}
                onClick={() => answer(request, false)}
                className="text-bleistift hover:text-graphit hover:underline disabled:opacity-50"
              >
                Ablehnen
              </button>
            </span>
          </li>
        ))}
      </ul>
      {error ? (
        <p role="alert" className="mt-2 text-[14px] text-typ-rot">
          {error}
        </p>
      ) : null}
    </section>
  )
}
