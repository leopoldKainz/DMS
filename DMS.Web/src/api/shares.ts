import { request } from './http'

export type Permission = 'Owner' | 'User'

export interface ShareRequestDto {
  id: string
  ownerId: string
  ownerUsername: string | null
  recieverId: string
  recieverUsername: string | null
  documentId: string
  documentName: string | null
  createdAt: string
}

const JSON_HEADERS = { 'Content-Type': 'application/json' }

export function createShareRequest(documentId: string, username: string) {
  return request<ShareRequestDto>('/ShareRequest', {
    method: 'POST',
    headers: JSON_HEADERS,
    body: JSON.stringify({ documentId, username }),
  })
}

export function listIncomingShares(signal?: AbortSignal) {
  return request<ShareRequestDto[]>('/ShareRequest/incoming', { signal })
}

export function listOutgoingShares(signal?: AbortSignal) {
  return request<ShareRequestDto[]>('/ShareRequest/outgoing', { signal })
}

export function acceptShareRequest(id: string) {
  return request<void>(`/ShareRequest/${id}/accept`, { method: 'POST' })
}

export function declineShareRequest(id: string) {
  return request<void>(`/ShareRequest/${id}/decline`, { method: 'POST' })
}

export function cancelShareRequest(id: string) {
  return request<void>(`/ShareRequest/${id}`, { method: 'DELETE' })
}

export function changePermission(documentId: string, userId: string, permission: Permission) {
  return request<void>(`/Document/${documentId}/users/${userId}`, {
    method: 'PUT',
    headers: JSON_HEADERS,
    body: JSON.stringify({ permission }),
  })
}

export function removeDocumentUser(documentId: string, userId: string) {
  return request<void>(`/Document/${documentId}/users/${userId}`, { method: 'DELETE' })
}

export function leaveDocument(documentId: string) {
  return request<void>(`/Document/${documentId}/leave`, { method: 'POST' })
}
