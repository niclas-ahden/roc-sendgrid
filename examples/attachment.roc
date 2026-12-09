## Builds an email with a file attached, read from disk with basic-cli's
## `Path.read_bytes!`, and sends it through an `http_send!` hook that prints
## the request instead of performing it. So it runs without an API key and
## without a network, like examples/dry_run.roc, and shows the attachment as
## the payload carries it. To really send, give the client the hook of
## examples/send.roc.
app [main!] {
	http: "https://github.com/roc-lang/http/releases/download/2.0.0/6ZUwqYhCS8PU9Mo6MF7oV82ET2o7KYb57CLKDq4cq4sS.tar.zst",
	pf: platform "https://github.com/niclas-ahden/basic-cli/releases/download/0.32.0/3MnQnCrtfe6XS5qx58MnAGU6iWk8i1N24MYfoejcWeax.tar.zst",
	sendgrid: "../package/main.roc",
}

import pf.Path
import pf.Stdout
import http.Response
import sendgrid.SendGrid

main! = |_args| {
	client = SendGrid.init({ http_send!: print_instead_of_sending!, api_key: "SG.not-a-real-key" })
	source = Path.read_bytes!(Path.utf8("examples/attachment.roc"))?

	response = SendGrid.send_email!(
		client,
		{
			from: { email: "noreply@example.com", name: Ok("Example") },
			to: [{ email: "user@example.com" }],
			subject: "A file from Roc",
			content: [{ mime_type: "text/plain", value: "The app that built this email is attached." }],
			attachments: [{ filename: "attachment.roc", mime_type: "text/plain", content: source }],
		},
	)?

	Stdout.line!("Status: ${response.status.to_str()}, message id: ${response.message_id}")
}

print_instead_of_sending! = |request| {
	Stdout.line!("${request.method_str()} ${request.uri()}")?
	Stdout.line!("")?
	Stdout.line!(Str.from_utf8_lossy(request.body()))?
	Stdout.line!("")?

	# What SendGrid answers when it accepts an email: 202, an empty body and
	# the id it gave the email.
	Ok(Response.from_status(202).add_header("X-Message-Id", "dry-run-message-id"))
}
