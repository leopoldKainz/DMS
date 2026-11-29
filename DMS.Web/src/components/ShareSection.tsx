import { useEffect, useState, type FormEvent } from 'react'
import { useNavigate } from 'react-router'
import type { DocumentUserDto } from '../api/documents'
import {
  cancelShareRequest,
  changePermission,
  createShareRequest,
  leaveDocument,
  listOutgoingShares,
  removeDocumentUser,
  type Permission,
  type ShareRequestDto,
} from '../api/shares'

const PERMISSION_LABEL: Record<Permission, string> = {
  Owner: 'Besitzer',
  User: 'Mitglied',
}

const ROW = 'flex flex-wrap items-center justify-between gap-x-4 gap-y-1 border-t border-linie py-3'
const LINK_BUTTON = 'text-bleistift hover:text-graphit hover:underline disabled:opacity-50'

interface Props {
  documentId: string
  users: DocumentUserDto[]
  currentUsername: string | null | undefined
  onChanged: () => void
}

export default function ShareSection({ documentId, users, currentUsername, onChanged }: Props) {
  const navigate = useNavigate()
  const [username, setUsername] = useState('')
  const [outgoing, setOutgoing] = useState<ShareRequestDto[]>([])
  const [outgoingVersion, setOutgoingVersion] = useState(0)
  const [message, setMessage] = useState<string | null>(null)
  const [error, setError] = useState<string | null>(null)
  const [busy, setBusy] = useState(false)
  const [confirmingLeave, setConfirmingLeave] = useState(false)

  const me = users.find((u) => currentUsername && u.username === currentUsername)
  const isOwner = me?.permission === 'Owner'
  const ownerCount = users.filter((u) => u.permission === 'Owner').length
  const isLastOwner = isOwner && ownerCount <= 1

  useEffect(() => {
    if (!isOwner) return
    const controller = new AbortController()
    listOutgoingShares(controller.signal)
      .then((requests) => setOutgoing(requests.filter((r) => r.documentId === documentId)))
      .catch(() => {})
    return () => controller.abort()
  }, [documentId, isOwner, outgoingVersion])

  const pending = isOwner ? outgoing : []

  function run(action: () => Promise<unknown>, after?: () => void, success?: string) {
    setBusy(true)
    setError(null)
    setMessage(null)
    action()
      .then(() => {
        if (success) setMessage(success)
        after?.()
      })
      .catch((e: Error) => setError(e.message))
      .finally(() => setBusy(false))
  }

  function share(e: FormEvent) {
    e.preventDefault()
    const name = username.trim()
    if (!name) return
    run(
      () => createShareRequest(documentId, name),
      () => {
        setUsername('')
        setOutgoingVersion((n) => n + 1)
      },
      `Anfrage an ${name} gesendet. Sobald ${name} annimmt, erscheint die Person hier.`,
    )
  }

  function togglePermission(user: DocumentUserDto) {
    const next: Permission = user.permission === 'Owner' ? 'User' : 'Owner'
    run(() => changePermission(documentId, user.userId, next), onChanged)
  }

  function remove(user: DocumentUserDto) {
    run(() => removeDocumentUser(documentId, user.userId), onChanged)
  }

  function cancel(request: ShareRequestDto) {
    run(() => cancelShareRequest(request.id), () => setOutgoingVersion((n) => n + 1))
  }

  function leave() {
    run(() => leaveDocument(documentId), () => navigate('/'))
  }

  return (
    <section className="mt-8 max-w-lg" aria-labelledby="share-heading">
      <h3 id="share-heading" className="text-[15px] text-bleistift">
        Personen mit Zugriff
      </h3>

      <ul className="mt-2 border-b border-linie text-[15px]">
        {users.map((user) => {
          const isMe = user === me
          return (
            <li key={user.userId} className={ROW}>
              <span className="min-w-0 break-words">
                {user.username ?? 'Unbekannt'}
                {isMe ? ' (du)' : ''}
                <span className="ml-2 text-[13px] text-bleistift">{PERMISSION_LABEL[user.permission]}</span>
              </span>
              {isOwner && !isMe ? (
                <span className="flex shrink-0 gap-3 text-[14px]">
                  <button type="button" disabled={busy} onClick={() => togglePermission(user)} className={LINK_BUTTON}>
                    {user.permission === 'Owner' ? 'Zum Mitglied machen' : 'Zum Besitzer machen'}
                  </button>
                  <button
                    type="button"
                    disabled={busy}
                    onClick={() => remove(user)}
                    className="text-bleistift hover:text-typ-rot hover:underline disabled:opacity-50"
                  >
                    Entfernen
                  </button>
                </span>
              ) : null}
            </li>
          )
        })}
        {pending.map((request) => (
          <li key={request.id} className={ROW}>
            <span className="min-w-0 break-words text-bleistift">
              {request.recieverUsername ?? 'Unbekannt'}
              <span className="ml-2 text-[13px]">Anfrage ausstehend</span>
            </span>
            <button
              type="button"
              disabled={busy}
              onClick={() => cancel(request)}
              className={`shrink-0 text-[14px] ${LINK_BUTTON}`}
            >
              Zurückziehen
            </button>
          </li>
        ))}
      </ul>

      {isOwner ? (
        <form onSubmit={share} className="mt-4 flex gap-2">
          <label className="min-w-0 flex-1">
            <span className="sr-only">Benutzername der Person, mit der du teilen willst</span>
            <input
              id="share-username"
              value={username}
              onChange={(e) => setUsername(e.target.value)}
              placeholder="Benutzername"
              autoComplete="off"
              className="block w-full rounded-[4px] border border-linie bg-white px-3 py-2 text-[15px] placeholder:text-bleistift/70 focus:border-mappe focus:outline-none"
            />
          </label>
          <button
            type="submit"
            disabled={busy || !username.trim()}
            className="shrink-0 rounded-[4px] bg-mappe px-4 py-2 text-[15px] font-medium text-white hover:brightness-110 disabled:opacity-50"
          >
            Teilen
          </button>
        </form>
      ) : null}

      {message ? (
        <p role="status" className="mt-3 text-[14px] text-mappe">
          {message}
        </p>
      ) : null}
      {error ? (
        <p role="alert" className="mt-3 text-[14px] text-typ-rot">
          {error}
        </p>
      ) : null}

      {me && !isLastOwner ? (
        <div className="mt-4 text-[15px]">
          {confirmingLeave ? (
            <div className="flex flex-wrap items-center gap-x-4 gap-y-2">
              <span>Zugriff auf dieses Dokument aufgeben?</span>
              <button
                type="button"
                disabled={busy}
                onClick={leave}
                className="rounded-[4px] bg-typ-rot px-3 py-1.5 font-medium text-white hover:brightness-95 disabled:opacity-50"
              >
                Verlassen
              </button>
              <button type="button" onClick={() => setConfirmingLeave(false)} className={LINK_BUTTON}>
                Bleiben
              </button>
            </div>
          ) : (
            <button
              type="button"
              onClick={() => setConfirmingLeave(true)}
              className="text-bleistift hover:text-typ-rot hover:underline"
            >
              Dokument verlassen
            </button>
          )}
        </div>
      ) : null}

      {isLastOwner && users.length > 1 ? (
        <p className="mt-4 text-[14px] text-bleistift">
          Du bist der einzige Besitzer. Mach jemand anderen zum Besitzer, um das Dokument verlassen zu können.
        </p>
      ) : null}
    </section>
  )
}
