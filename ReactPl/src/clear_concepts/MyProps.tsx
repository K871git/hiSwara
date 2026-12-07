type props = {
  title: string;
  subTitle: string;
  color?: string;
};

export default function MyProps({ title, subTitle, color = "#ffffff" }: props) {
  return (
    <>
      <style>{`
  .container {
    padding: 12px 16px;
    border-left: 3px solid #6366f1;
    background: rgba(136, 176, 228, 0.92);
    border-radius: 8px;
  }

  .container p:first-child {
    font-size: 16px;
    font-weight: 600;
    color: #ff943d;
    margin: 0 0 6px;
  }

  .container p:last-child {
    font-size: 13px;
    color: #dfd28d;
    margin: 0;
    line-height: 1.5;
  }
`}</style>

      <div className="container">
        <p>{title}</p>
        <p>{subTitle}</p>
      </div>
    </>
  );
}
