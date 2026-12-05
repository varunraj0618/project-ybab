import { PageHeader, EmptyState } from '../components/ui';
export function Placeholder({ title }: { title: string }) {
  return <div className="page"><PageHeader back title={title} /><EmptyState title="Coming up next" body="This screen is being built." /></div>;
}
